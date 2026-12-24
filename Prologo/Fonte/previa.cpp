// Rasterizador de prévia. Coordenadas de câmera e deformação vêm do Blender.
#include <cmath>
#include <algorithm>
#include <vector>
#include <cstdint>
#include <cstdio>
#include <jpeglib.h>
using namespace std;
struct V {
    float x,y,z;
    V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
    V operator*(float f)const{return {x*f,y*f,z*f};}
    V operator*(V b)const{return {x*b.x,y*b.y,z*b.z};}
    float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
    float len()const{return sqrtf(dot(*this)+1.e-12f);}
    V norm()const{return *this*(1.f/len());}
};
const V white={1,1,1};
inline float sat(float x){return min(1.f,max(0.f,x));}
inline float sq(float v){return v*v;}
inline V mix(V a,V b,float f){return a+(b-a)*f;}
struct Tex {
    int w,h;float emission;vector<unsigned char> bytes;
    V read(int i){auto p=bytes.data()+i*3;return V{float(p[0]),float(p[1]),float(p[2])};}
    V sample(float x,float y){
        if(w==1)return read(0);
        x=(x-floorf(x))*(w-1.001f);y=(y-floorf(y))*(h-1.001f);
        int i=int(x)+w*int(y);
        return mix(mix(read(i),read(i+1),x-int(x)),mix(read(i+w),read(i+w+1),x-int(x)),y-int(y));
    }
};
static vector<Tex> M;
extern "C" void mat_add(int w,int h,float emit,unsigned char* p){
    M.push_back({w,h,emit,vector<unsigned char>(p,p+w*h*3)});
}
struct P{V pos,n;float u,v,mat;};
struct Hit{float depth;int id;float a,b;};
struct Camera{V eye,x,y,z;float focus,focal;};
const int S=832;
static vector<float> shadow(S*S);
static vector<Hit> buf;
static vector<V> colors;
static vector<uint8_t> rgb;
inline float edge(float x,float y,float i,float j){return x*j-y*i;}
template<bool SHADOW>
void tri(const P* t,int n,int W,int H,Camera cam,V light){
    for(int j=0;j<n;j+=3){
        const P* p=t+j;
        V v[3];bool skip=false;
        for(int k=0;k<3;k++){
            V b=p[k].pos-(SHADOW?light:cam.eye);
            float d=SHADOW?-b.z:b.dot(cam.z);
            if(d<.012f){skip=true;break;}
            float iz=1.f/d;
            float ax=(SHADOW?b.x:cam.x.dot(b))*cam.focal*iz+W*.5f;
            float ay=(SHADOW?b.y:-cam.y.dot(b))*cam.focal*iz+H*.5f;
            v[k]={ax,ay,iz};
        }
        if(skip)continue;
        auto a=v[0],b=v[1],c=v[2];
        int l=max(0,int(ceilf(min({a.x,b.x,c.x})))),r=min(W-1,int(floorf(max({a.x,b.x,c.x}))));
        int y0=max(0,int(ceilf(min({a.y,b.y,c.y})))),y1=min(H-1,int(floorf(max({a.y,b.y,c.y}))));
        if(l>r||y0>y1)continue;
        auto u=a-c,w=b-c;
        float det=edge(u.x,u.y,w.x,w.y);
        if(fabs(det)<.00001f)continue;
        float ax=w.y/det,ay=-w.x/det,bx=-u.y/det,by=u.x/det;
        for(int y=y0;y<=y1;y++){
            float o=(y-c.y)*ay,s=(y-c.y)*by;
            for(int x=l;x<=r;x++){
                float alpha=ax*(x-c.x)+o,beta=bx*(x-c.x)+s;
                if(alpha<-.000003f||beta<-.000003f||alpha+beta>1.000003f)continue;
                int k=x+W*y;
                float depth=c.z+u.z*alpha+w.z*beta;
                if(SHADOW){shadow[k]=max(depth,shadow[k]);}
                else if(depth>buf[k].depth){buf[k]={depth,j,a.z*alpha/depth,b.z*beta/depth};}
            }
        }
    }
}
inline float vis(V p,V light,V n){
    V b=p-light;float d=-b.z;
    if(d<.1f)return 1.f;
    int x=int(S*.5f+b.x*S*.42f/d),y=int(S*.5f+b.y*S*.42f/d);
    if(x<8||x>=S-8||y<8||y>=S-8)return 1.f;
    float z=1.f/max(.07f,d-.018f-.019f*(1-abs(n.z))),f=0;
    for(int i=-4;i<=4;i+=2)for(int j=-4;j<=4;j+=2)
        f+=shadow[(y+i)*S+x+j]<z;
    float edgeFade=sat((min({x,y,S-x,S-y})-8)*.014f);
    return 1-edgeFade*(1-.04f*f);
}
inline float lambert(V n,V l){return sat((n.dot(l.norm())+.2f)*.83333f);}
inline V lit(V c,V n,V l,float p){
    return c*(p*lambert(n,l)/(.84f+l.dot(l)));
}
inline uint8_t channel(float x){
    x=(x-82)*1.071f+81;
    if(x>210)x=210+(x-210)/(1+(x-210)/46);
    return uint8_t(clamp(x,1.f,255.f));
}
extern "C" void draw(int W,int H,Camera* camera,P* data,int N,const char* fname,int mode){
    Camera cam=*camera;cam.focal*=W/36.f;
    V light=mode==1?V{7.82f,-.4f,2.26f}:V{-.09f,-.14f,2.21f};
    int size=W*H;
    buf.assign(size,{});colors.resize(size);rgb.resize(size*3);
    std::fill(shadow.begin(),shadow.end(),0);
    #pragma omp parallel sections num_threads(2)
    {
        #pragma omp section
        {tri<false>(data,N,W,H,cam,light);}
        #pragma omp section
        {if(mode!=2){Camera sh={};sh.focal=S*.42f;tri<true>(data,N,S,S,sh,light);}}
    }
    int offsets[16][2]={{5,0},{-5,0},{0,5},{0,-5},{9,9},{-9,-9},{9,-9},{-9,9},{20,5},{-20,-5},{-5,20},{5,-20},{14,24},{-14,-24},{-24,14},{24,-14}};
    #pragma omp parallel for num_threads(9) schedule(static)
    for(int y=0;y<H;y++)for(int x=0;x<W;x++){
        int k=x+y*W;auto g=buf[k];
        if(g.depth==0){colors[k]=mode==2?mix({196,157,124},{49,76,98},sat((cam.z.z+cam.y.z*(H*.5f-y)/cam.focal)*4.8f)):V{42,42,46};continue;}
        const P *p=data+g.id;float a=g.a,b=g.b,h=1-a-b;
        V pos=p[0].pos*a+p[1].pos*b+p[2].pos*h;
        V n=(p[0].n*a+p[1].n*b+p[2].n*h).norm();
        auto &m=M[int(p->mat)];
        V al=m.sample(a*p[0].u+b*p[1].u+h*p[2].u,a*p[0].v+b*p[1].v+h*p[2].v);
        V tocam=(cam.eye-pos).norm();
        if(n.dot(tocam)<-.01f)n=n*-1;
        auto spec=[&](V l,float spread){float s=sat((l.norm()+tocam).norm().dot(n));return 1.f/(1.f+spread*(1.f-s));};
        if(mode==2){
            V sun=V{-1,2,.65f}.norm();
            float fog=sat((1/g.depth-6)*.059f);
            V col=al*(V{.55f,.65f,.79f}*(.9f+n.z*.2f)+V{.75f,.50f,.29f}*lambert(n,sun));
            col=col+V{146,91,46}*(spec(sun,132)*sat(n.z));
            colors[k]=mix(col+al*m.emission,{196,157,124},fog);continue;
        }
        float o=0,inv=g.depth;
        if(x>24&&x<W-25&&y>24&&y<H-25){
            float dist=1.f/inv,dx=dist/cam.focal;
            for(auto&off:offsets){
                float t=buf[k+off[0]+off[1]*W].depth;
                if(t<.001f)continue;
                float dz=1.f/t-dist;
                if(fabsf(dz)>.12f)continue;
                V v=cam.x*(dx*off[0])-cam.y*(dx*off[1])+cam.z*dz;
                float len=v.len();
                o+=sat((n.dot(v)-.0008f)/len-.078f)*sat(1-len*7.4f);
            }
        }
        float occ=1.f-min(.47f,o*.083f);
        float visibility=.38f+.62f*vis(pos,light,n);
        V L=light-pos;
        V illum,glint;
        float rim=sq(1.f-sat(n.dot(tocam)));
        if(mode==0){
            illum=V{.128f,.106f,.115f}+white*(.234f*sq(sat(1.55f-abs(pos.z-1.24f)*2.8f))*sat(2.46f-sqrtf(pos.x*pos.x+pos.y*pos.y)*1.58f)*sat(n.dot(tocam)+.24f))+lit({1,.736f,.48f},n,L,3.12f*visibility)
             +lit({.36f,.62f,1},n,V{-2.32f,.28f,1.83f}-pos,2.07f)
             +lit({1,.69f,.43f},n,V{1.53f,1.61f,1.92f}-pos,2.64f)
             +lit({1,.8f,.55f},n,V{-.43f,-1.99f,1.49f}-pos,1.17f);
            glint=V{25,18,11}*(spec(L,65)*visibility)+V{23,21,19}*(rim*sat(.58f+n.z));
        }else{
            V tv=V{8,.74f,1.28f}-pos;
            V lamp=V{9.53f,-2.09f,1.62f}-pos;
            illum=V{.11f,.134f,.17f}+lit({1,.652f,.39f},n,L,1.24f*visibility)
              +lit({.34f,.68f,1},n,tv,2.88f)+lit({1,.48f,.235f},n,lamp,3.54f)
              +lit({.46f,.60f,1},n,V{7,-2.33f,1.91f}-pos,1.18f);
            glint=V{29,41,52}*spec(tv,80)+V{37,23,14}*(spec(lamp,40)+rim*.59f);
        }
        V mul={sqrtf(illum.x),sqrtf(illum.y),sqrtf(illum.z)};
        V col=(al*mul+glint)*occ;
        if(m.emission>.01f)col=al*(.65f+m.emission*.56f);
        colors[k]=col;
    }
    #pragma omp parallel for num_threads(9)
    for(int y=0;y<H;y++)for(int x=0;x<W;x++){
        int i=x+W*y;V c=colors[i];
        float depth=buf[i].depth;
        float blur=min(.006f*W,abs(1/cam.focus-depth)*sq(cam.focal/W)*.0098f*W);
        if(blur>.91f&&x>9&&x<W-10&&y>9&&y<H-10&&mode!=2){
            float count=1;
            for(auto&off:offsets){
                int s=i+int(roundf(blur*off[0]/23.f))+W*int(roundf(blur*off[1]/23.f));
                if(abs(buf[s].depth-depth)>.21&&depth<1/cam.focus)continue;
                c=c+colors[s];count++;
            }
            c=c*(1/count);
        }
        float v=1-.43f*(sq(float(x)/W-.5f)+sq(float(y)/H-.5f));
        c=c*v+V{1,3,5};
        rgb[3*i]=channel(c.x);rgb[3*i+1]=channel(c.y);rgb[3*i+2]=channel(c.z);
    }
    jpeg_compress_struct c; jpeg_error_mgr e;
    c.err=jpeg_std_error(&e);jpeg_create_compress(&c);FILE*f=fopen(fname,"wb");
    if(!f)return;
    jpeg_stdio_dest(&c,f);c.image_width=W;c.image_height=H;c.input_components=3;c.in_color_space=JCS_RGB;
    jpeg_set_defaults(&c);jpeg_set_quality(&c,94,true);jpeg_start_compress(&c,true);
    while(c.next_scanline<c.image_height){auto p=rgb.data()+c.next_scanline*W*3;jpeg_write_scanlines(&c,&p,1);}
    jpeg_finish_compress(&c);fclose(f);jpeg_destroy_compress(&c);
}

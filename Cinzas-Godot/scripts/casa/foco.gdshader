// Desfoque seletivo por distância à câmera. Só a imagem 3D entra no filtro.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D cena : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D profundidade : hint_depth_texture, repeat_disable, filter_nearest;
uniform float foco = 1.0;
void vertex() {
    POSITION = vec4(VERTEX.xy,1.,1.);
}
void fragment() {
    float z = textureLod(profundidade,SCREEN_UV,0.).x;
    vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,z,1.);
    float raio = 1.60 * step(.00001,z) * smoothstep(foco+.25,foco+1.84,-p.z / p.w);
    vec3 tex = textureLod(cena,SCREEN_UV,0.).rgb;
    if (raio>.18) {
        for(int i=0;i<10;i++) {
            float t = float(i)*2.399963;
            vec2 uv = SCREEN_UV + vec2(cos(t), sin(t))*sqrt((float(i)+1.)*.1)*raio/VIEWPORT_SIZE;
            tex += textureLod(cena,uv,0.).rgb;
        }
        tex /= 11.;
    }
    ALBEDO = tex;
    ALPHA = 1.;
}

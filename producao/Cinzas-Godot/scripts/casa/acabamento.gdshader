shader_type canvas_item;
render_mode unshaded;
uniform sampler2D img : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
    vec2 delta = (SCREEN_UV - 0.5) * vec2(1.06,1.15);
    vec3 rgb = textureLod(img,SCREEN_UV,0.0).rgb;
    float light = dot(rgb,vec3(0.299,0.587,0.114));
    rgb = mix(vec3(light),rgb,.91);
    rgb = max(vec3(0.0),rgb*1.04-.024);
    rgb += vec3(.003,.008,.017)*(1.-smoothstep(.0,.56,light));
    rgb *= 1.0 - .36*smoothstep(.04,.55,dot(delta,delta));
    COLOR = vec4(rgb,1.0);
}

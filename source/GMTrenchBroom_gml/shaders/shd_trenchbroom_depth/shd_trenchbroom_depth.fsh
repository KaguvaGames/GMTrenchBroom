precision highp float;
varying vec4 v_at;

void main()
{
    float far = v_at.w > 0.5 ? v_at.x : length(v_at.xyz);
    vec3 depth = fract(clamp(far, 0.0, 0.9999) * vec3(1.0, 255.0, 65025.0));
    gl_FragColor = vec4(depth - depth.yzz * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
}

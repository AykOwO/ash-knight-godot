shader_type canvas_item;
// Pinta o cavaleiro conforme a estamina: a arte é vermelha; daqui sai o vermelho vivo,
// o vinho, o cinza claro e o cinza escuro. COLOR já vem com a textura e o modulate.

uniform float saturacao = 1.0;   // 0 = cinza, 1 = original, >1 = mais vivo
uniform float brilho = 1.0;
uniform vec3 matiz = vec3(1.0);  // tinge só as partes coloridas (o pano vermelho)

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float cor = smoothstep(0.05, 0.25, length(c.rgb - vec3(l)));
	vec3 r = mix(vec3(l), c.rgb, saturacao);
	r *= mix(vec3(1.0), matiz, cor);
	COLOR = vec4(clamp(r * brilho, 0.0, 1.0), c.a);
}

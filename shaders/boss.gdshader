shader_type canvas_item;
// 魔王程式動態：拍翅（機翼上下擺）、漩渦（觸手／圓盤扭動）、亮部脈動發光、蓄力發光、被擊中閃白
uniform float flash = 0.0;
uniform float flap_amp = 0.0;     // 拍翅幅度（UV 比例）
uniform float flap_speed = 3.0;
uniform float swirl_amp = 0.0;    // 扭動幅度（弧度）
uniform float glow_amp = 0.5;     // 亮部（引擎、核心、眼睛）脈動強度
uniform float charge = 0.0;       // 開火前蓄力發光 0~1
uniform float pad = 0.08;         // 四周留白，讓擺動不會被切掉

varying vec4 vcol;
void vertex() { vcol = COLOR; }

void fragment() {
	vec2 uv = (UV - 0.5) * (1.0 + 2.0 * pad) + 0.5;
	vec2 c = uv - 0.5;
	// 拍翅：離中心線越遠，上下位移越大
	float ax = abs(c.x) * 2.0;
	uv.y += pow(ax, 1.6) * flap_amp * sin(TIME * flap_speed);
	// 扭動：外圈扭得比內圈多
	c = uv - 0.5;
	float r = length(c) * 2.0;
	float ang = swirl_amp * sin(TIME * 1.7 - r * 5.0) * r;
	c = vec2(c.x * cos(ang) - c.y * sin(ang), c.x * sin(ang) + c.y * cos(ang));
	uv = c + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		float lum = max(col.r, max(col.g, col.b));
		float hot = smoothstep(0.72, 1.0, lum);
		float pulse = 0.5 + 0.5 * sin(TIME * 5.0);
		col.rgb += col.rgb * hot * (glow_amp * pulse * 0.7 + charge * 1.3);
		col *= vcol;
		col.rgb = mix(col.rgb, vec3(1.0), flash);
		COLOR = col;
	}
}

shader_type canvas_item;
// 戰機側傾（沿機身縱軸翻滾）的假 3D 效果
// roll > 0：右翼下沉（往右轉）；roll < 0：左翼下沉（往左轉）
uniform float roll = 0.0;
uniform float persp = 0.38;     // 透視強度：抬起的機翼看起來更大
uniform float light = 0.5;      // 明暗：抬起的機翼較亮、下沉的較暗

varying vec4 vcol;
void vertex() { vcol = COLOR; }

void fragment() {
	float c = cos(roll);
	float cx = (UV.x - 0.5) * 2.0;
	float s = cx / max(c, 0.05);          // 還原到原圖的橫向位置
	float z = -s * sin(roll);             // 朝鏡頭的高度
	float k = 1.0 - z * persp;
	float sv = 0.5 + (UV.y - 0.5) * k;
	vec2 suv = vec2(s * 0.5 + 0.5, sv);
	if (abs(s) > 1.0 || sv < 0.0 || sv > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col = texture(TEXTURE, suv);
		col.rgb *= 1.0 + z * light;
		COLOR = col * vcol;
	}
}

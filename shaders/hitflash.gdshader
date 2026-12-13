shader_type canvas_item;
// 被擊中閃白：flash 0~1，把顏色往白色（或指定色）混合，透明度不變
uniform float flash = 0.0;
uniform vec3 flash_color = vec3(1.0, 1.0, 1.0);
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color, flash);
}

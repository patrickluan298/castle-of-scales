shader_type canvas_item;

varying vec4 tom_do_cenario;

void vertex() {
	tom_do_cenario = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	// Recorta a grama pela cor original, antes da iluminação do cenário.
	if (pixel.g > pixel.r + 0.012 && pixel.g > pixel.b + 0.055) {
		discard;
	}
	COLOR = pixel * tom_do_cenario;
}

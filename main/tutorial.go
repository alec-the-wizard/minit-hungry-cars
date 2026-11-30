embedded_components {
  id: "bar"
  type: "sprite"
  data: "default_animation: \"pixel\"\n"
  "material: \"/builtins/materials/sprite.material\"\n"
  "size {\n"
  "  x: 4.6\n"
  "  y: 0.86\n"
  "}\n"
  "size_mode: SIZE_MODE_MANUAL\n"
  "textures {\n"
  "  sampler: \"texture_sampler\"\n"
  "  texture: \"/assets/ui/pixel.atlas\"\n"
  "}\n"
  ""
  position {
    z: 0.01
  }
}
embedded_components {
  id: "hint"
  type: "label"
  data: "size {\n"
  "  x: 900.0\n"
  "  y: 96.0\n"
  "}\n"
  "font: \"/assets/fonts/game.font\"\n"
  "material: \"/builtins/fonts/label-df.material\"\n"
  ""
  position {
    z: 0.02
  }
  scale {
    x: 0.0068
    y: 0.0068
    z: 0.0068
  }
}

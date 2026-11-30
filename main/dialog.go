embedded_components {
  id: "overlay"
  type: "sprite"
  data: "default_animation: \"pixel\"\n"
  "material: \"/builtins/materials/sprite.material\"\n"
  "size {\n"
  "  x: 1.0\n"
  "  y: 1.0\n"
  "}\n"
  "size_mode: SIZE_MODE_MANUAL\n"
  "textures {\n"
  "  sampler: \"texture_sampler\"\n"
  "  texture: \"/assets/ui/pixel.atlas\"\n"
  "}\n"
  ""
}
embedded_components {
  id: "panel"
  type: "sprite"
  data: "default_animation: \"pixel\"\n"
  "material: \"/builtins/materials/sprite.material\"\n"
  "size {\n"
  "  x: 7.2\n"
  "  y: 3.9\n"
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
  id: "line_hunt"
  type: "label"
  data: "size {\n"
  "  x: 900.0\n"
  "  y: 96.0\n"
  "}\n"
  "color {\n"
  "  x: 0.35\n"
  "  z: 0.4\n"
  "}\n"
  "text: \"Hunt GREEN cars.\"\n"
  "font: \"/assets/fonts/game.font\"\n"
  "material: \"/builtins/fonts/label-df.material\"\n"
  ""
  position {
    y: 0.95
    z: 0.02
  }
  scale {
    x: 0.01291667
    y: 0.01291667
    z: 0.01291667
  }
}
embedded_components {
  id: "line_avoid"
  type: "label"
  data: "size {\n"
  "  x: 900.0\n"
  "  y: 96.0\n"
  "}\n"
  "color {\n"
  "  y: 0.25\n"
  "  z: 0.25\n"
  "}\n"
  "text: \"Avoid RED cars.\"\n"
  "font: \"/assets/fonts/game.font\"\n"
  "material: \"/builtins/fonts/label-df.material\"\n"
  ""
  position {
    y: 0.2
    z: 0.02
  }
  scale {
    x: 0.01291667
    y: 0.01291667
    z: 0.01291667
  }
}
embedded_components {
  id: "line_follow"
  type: "label"
  data: "size {\n"
  "  x: 900.0\n"
  "  y: 96.0\n"
  "}\n"
  "text: \"Your car follows your finger.\"\n"
  "font: \"/assets/fonts/game.font\"\n"
  "material: \"/builtins/fonts/label-df.material\"\n"
  ""
  position {
    y: -0.55
    z: 0.02
  }
  scale {
    x: 0.0085
    y: 0.0085
    z: 0.0085
  }
}
embedded_components {
  id: "ok_bar"
  type: "sprite"
  data: "default_animation: \"pixel\"\n"
  "material: \"/builtins/materials/sprite.material\"\n"
  "size {\n"
  "  x: 2.2\n"
  "  y: 0.72\n"
  "}\n"
  "size_mode: SIZE_MODE_MANUAL\n"
  "textures {\n"
  "  sampler: \"texture_sampler\"\n"
  "  texture: \"/assets/ui/pixel.atlas\"\n"
  "}\n"
  ""
  position {
    y: -1.35
    z: 0.02
  }
}
embedded_components {
  id: "ok_label"
  type: "label"
  data: "size {\n"
  "  x: 320.0\n"
  "  y: 96.0\n"
  "}\n"
  "text: \"OK\"\n"
  "font: \"/assets/fonts/game.font\"\n"
  "material: \"/builtins/fonts/label-df.material\"\n"
  ""
  position {
    y: -1.35
    z: 0.03
  }
  scale {
    x: 0.01041667
    y: 0.01041667
    z: 0.01041667
  }
}

# Downloaded Godot shader references

These are the five original shader snippets shortlisted in [the project review](../godot-shader-shortlist.md). They are intentionally stored as `.gdshader.txt`: Godot will not load them as active shader resources, and no project scene or export setting was changed. Downloaded from the author posts on December 19, 2026 (US Central). HTML wrappers were removed and HTML entities decoded; the shader code was not adapted. No demo assets, textures, images, projects, or commercial pack contents are included.

| File | Upstream and attribution | Code license |
| --- | --- | --- |
| `snow-cover.gdshader.txt` | [Snow Cover Shader](https://godotshaders.com/shader/snow-cover-shader-snow-that-builds-up-and-thickens-the-mesh/), gennai (2026) | MIT |
| `wet-floor.gdshader.txt` | [Wet Floor Shader with Puddles](https://godotshaders.com/shader/wet-floor-shader-with-puddles/), gennai (2026) | MIT |
| `anchored-wind.gdshader.txt` | [Vertex-paint-controlled 3D wind sway](https://godotshaders.com/shader/vertex-paint-controlled-simple-wind-sway-shader/), buddhanomad (2025) | MIT |
| `rising-smoke.gdshader.txt` | [Rising Column on One Quad](https://godotshaders.com/shader/smoke-shader-rising-column-on-one-quad/), gennai (2026) | MIT |
| `stochastic-terrain.gdshader.txt` | [Triplanar Stochastic Terrain](https://godotshaders.com/shader/triplanar-stochastic-terrain-shader/), DevUndead (2024) | MIT |

Each upstream page declares MIT for the shader code. Retain the original inline notices and the accompanying [MIT license](MIT.txt) if copying or adapting any snippet. Verify renderer behavior, visual gain, and scope in an isolated test before integrating. First suggested test: snow cover on a non-walkable Wind-Bell overhang, leaving the walking-snow system unchanged.

`SHA256SUMS` covers the five extracted code files.

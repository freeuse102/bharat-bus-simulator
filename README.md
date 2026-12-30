# Bharat Bus Simulator (भारत बस सिम्युलेटर)

**Godot 4.7.2** se bana **Android-optimized 3D Indian Bus Simulator** — real left-hand Indian highway driving (**NH-27: Lucknow Bus Adda → Jaipur Pink City ISBT**), **Sarkari Roadways** & **Volvo AC 9600** buses, **3-mode Poly Haven HDRI skies (`DAY / SUNSET / RAIN NIGHT`)**, **wet puddle reflection shader**, **real CC0 Indian vehicle GLBs**, **virtual steering wheel + multitouch arrows**, **49-bone skeletal passengers with fixed forward-back stride**, **stair-to-seat boarding**, **Shree Ji Highway Dhaba break**, aur **Bharat Indian Fuel petrol pump** ke saath!

## Phase 2B Major Upgrades (Cinema Look + Pendulum Leg Fix + Steering Wheel + Real Vehicle GLBs)
- **Fixed Pendulum Legs Mathematically ([passenger_actor.gd](scripts/ai/passenger_actor.gd)):**
  - Replaced local-X rotation with exact **character-space bone axis math** (`g_rest.basis.inverse()`), verified in Godot 4.7.2: `Foot.L` swings **straight forward (`dX = 0.0000 m, dZ = -0.521 m`)** with zero clock-pendulum sway and arms lowered cleanly along the torso!
- **10-Technique Cinema Graphics Pipeline ([atmosphere_manager.gd](scripts/core/atmosphere_manager.gd), [wet_highway.gdshader](shaders/wet_highway.gdshader), [mesh_shapes.gd](scripts/core/mesh_shapes.gd)):**
  1. **Displacement Hills:** Multi-octave vertex-displaced rocky Aravalli hills (zero smooth spheres!).
  2. **Clear Coat Car Paint:** Glossy automotive clear coat on Sarkari, Volvo AC, and every CC0 traffic vehicle!
  3. **Contact Ambient Occlusion:** Soft radial dark AO shadow planes underneath every bus, vehicle, and passenger!
  4. **Real Poly Haven 1k HDRI Skies:** `DAY` (`kloppenheim_06_puresky`), `SUNSET` (`belfast_sunset_puresky`), and default `RAIN NIGHT` (`aarfontein_night` — *"Thandi Raat, Garam Dhaba"*!) switchable live via the top-right **`SKY / RAIN`** button!
  5. **Wet Road Roughness Map Shader:** Rain-darkened asphalt (`0.86` dry matte → `0.30` wet sheen → `0.05` glossy puddles).
  6. **Puddle Reflections & Rain Ripples:** Specular Fresnel sky/light sheen + animated rain ripples across highway puddles!
  7. **Particle Systems:** Falling rain streaks, rear **tire water spray**, bus **diesel exhaust**, and **Dhaba tandoor warm smoke/steam**!
  8. **Volumetric-Style Headlight Beams + Mist Fog:** Additive glowing translucent headlight cones in rain/night mist & brighter `DIP` high-beam flash!
  9. **ACES Color Grading + Soft Glow/Bloom:** Cool blue rainy night contrasting warm amber Dhaba bulbs, Petrol Pump LEDs & route board!
- **Real CC0 Indian & Highway Vehicle GLBs ([vehicle_mesh_factory.gd](scripts/ai/vehicle_mesh_factory.gd)):**
  - Replaced boxy traffic with textured CC0 `.glb` models: **Indian Auto-Rickshaw**, **Indian Decorated Truck**, **Cargo Truck**, **Indian State Transport Bus**, **Indian Tourist Bus**, **Intercity Coach Bus**, **Classic Indian Sedan**, **Silver Sedan**, **Red SUV**, **Sport Motorcycle**, plus **Indian Tea Stall GLB** at Shree Ji Highway Dhaba!
- **Interactive Virtual Steering Wheel + Fixed Symmetric Arrow Steering ([steering_wheel.gd](scripts/ui/steering_wheel.gd), [hud.gd](scripts/ui/hud.gd), [bus_controller.gd](scripts/bus/bus_controller.gd)):**
  - Toggle **`WHEEL` / `ARROWS`** live! Smooth multitouch-safe drag wheel with self-centering spring return + fixed symmetric progressive curve (`RIGHT: dx=+0.957, yaw=-0.190 | LEFT: dx=-0.957, yaw=+0.190`, `diff = 0.0000 rad`).

## v3.0 Upgrades (Purani Haveli v2.0 CC0 Pipeline + Reversed Traffic Fix + Real Coach Exterior + Authentic Indian Audio)
- **Fixed Wrong-Way / Reversed Traffic Facing ([vehicle_mesh_factory.gd](scripts/ai/vehicle_mesh_factory.gd), [traffic_manager.gd](scripts/ai/traffic_manager.gd)):**
  - Verified via 10-slice Z-vertex profiling that all 10 CC0 vehicle GLBs face local `+Z` forward; rotated spawned meshes `180°` around Y so every vehicle faces local `-Z` forward matching Godot headlights, brake lights, and LHT yaw math (`Northbound: yaw = 0.0`, `Southbound: yaw = PI`).
  - Upgraded all highway AI vehicles and terminal buses to `CharacterBody3D` physics with `move_and_slide()`, gravity, `floor_max_angle`, and `floor_snap_length`.
- **Real CC0 Player Coach Exteriors ([bus_builder.gd](scripts/bus/bus_builder.gd), [bus_controller.gd](scripts/bus/bus_controller.gd)):**
  - Replaced boxy player bus exterior with full-length glossy Clear Coat CC0 coaches: `bus_intercity.glb` (**Volvo AC 9600**) and `bus_tour.glb` (**Sarkari Roadways**), switching seamlessly to the hollow `InteriorCabinShell` with live side mirrors in **`CABIN 360°`** view.
  - Dynamically aligns route boards, number plates, headlights, taillights, indicators, beam cones, bumper camera, and diesel exhaust puffs to the measured scaled GLB coach AABB.
- **Engine, PBR Textures & Smart GLB Pipeline ([project.godot](project.godot), [texture_factory.gd](scripts/core/texture_factory.gd), [model_library.gd](scripts/core/model_library.gd), [fetch_cc0_assets.py](tools/fetch_cc0_assets.py)):**
  - Godot **4.7.2 Mobile renderer**, **Jolt Physics**, `ETC2/ASTC`, `MSAA 3D`, `2048` directional & positional shadows.
  - 10 scanned **Poly Haven 1k PBR texture sets** (Diffuse + OpenGL Normal + Roughness) with anisotropic mipmap filtering and Godot `process/size_limit=512` for Android VRAM efficiency.
  - 7 binary-packed **Poly Haven CC0 `.glb` props** (`.bin <= 2 MB`) + 12 additional **Quaternius CC0 street & survival props** across Lucknow/Jaipur terminals, Shree Ji Dhaba, roadside stops, and NHAI Toll Plaza.
- **CharacterBody3D Passengers, Cutscenes & Mobile FX Shader ([passenger_actor.gd](scripts/ai/passenger_actor.gd), [cutscene_director.gd](scripts/cutscenes/cutscene_director.gd), [screen_fx.gdshader](shaders/screen_fx.gdshader)):**
  - Passengers use `CharacterBody3D` physics, per-character Indian outfit recoloring, `BoneAttachment3D` props on `Hand.R`/`Hand.L`, idle breathing, and zero-pendulum stride.
  - Cheap `canvas_item` screen shader (film grain, speed vignette, fade/blackout, blink, collision edge pulse) + skippable letterbox departure/arrival cutscenes.
- **Studio OGG Audio + Authentic Indian Air Horns ([audio_manager.gd](scripts/autoload/audio_manager.gd), [upgrade_indian_audio.py](tools/upgrade_indian_audio.py)):**
  - 10 pooled `AudioStreamPlayer` voices, looping OGG ambience/rain/cabin/engine beds with cabin muffling, surface-aware pitch-jittered footsteps, and heavy impacts.
  - Dual-layer diesel engine rumble (`engine_loop.ogg` pitched down + low sub-growl) and multi-harmonic brassy Indian dual-tone air horn (`horn_indian.wav`), 7-note highway fanfare (`horn_musical.wav`), `air_brake.wav`, and `door_pneumatic.wav`.
- **Headless QA & Android CI ([tools/qa_verify.gd](tools/qa_verify.gd), [.github/workflows/build_android.yml](.github/workflows/build_android.yml)):**
  - Verifies every `.glb` loads, skeleton bones (`Hand.L`/`Hand.R`), `0` wrong-way traffic vehicles, `0` blocked terminal waypoint physics raycasts, player GLB shell, audio pool/loops, `process/size_limit=512` imports, steering symmetry, and stride math before exporting the debug APK via GitHub Actions.

## Asset Credits & Attribution
- **Oculus Audio Pack 1 — Audio (CC BY 4.0):** [facebookincubator/Meta-open-sound](https://github.com/facebookincubator/Meta-open-sound) — Creative Commons Attribution 4.0 International (CC BY 4.0), Meta / Oculus. Full mapping in [assets/audio/ATTRIBUTION.md](assets/audio/ATTRIBUTION.md).
- **3D Models & PBR Textures (CC0 1.0):** Full list in [assets/models/CREDITS.md](assets/models/CREDITS.md):
  - **Vehicles & Roadside Buildings (CC0 1.0):** [mint.gg / mintdotgg/free-3d-models](https://github.com/mintdotgg/free-3d-models).
  - **Skeletal Humans, Trees, Bushes, Street & Survival Props (CC0 1.0):** [Quaternius](https://quaternius.com/) via `trebeljahr/quaternius-showcase`.
  - **1k HDRI Skies, Props & PBR Textures (CC0 1.0):** [Poly Haven](https://polyhaven.com/).
- **Signs, Liveries & Indian Horn/Pneumatic Audio (CC0):** Generated in-repo via [tools/generate_assets.py](tools/generate_assets.py) and [tools/upgrade_indian_audio.py](tools/upgrade_indian_audio.py).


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

## CC0 Asset Credits
- **3D Indian Vehicles & Tea Stall (CC0 1.0):** [mint.gg / mintdotgg/free-3d-models](https://github.com/mintdotgg/free-3d-models) (Public Domain CC0 1.0).
- **Skeletal Humans, Trees, Bushes & Streetlights (CC0 1.0):** [Quaternius](https://quaternius.com/) via `trebeljahr/quaternius-showcase`.
- **1k HDRI Skies & PBR Textures (CC0 1.0):** [Poly Haven](https://polyhaven.com/).
- **Signs, Liveries & Procedural Audio:** Generated via `tools/generate_assets.py`.

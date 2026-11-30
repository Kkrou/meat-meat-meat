VEFECTS - WIND VFX for GODOT
Version 1.0.3

15 wind effects: drifting tree leaves (grayscale, colored, closer and extreme variants), flower petals, grass
blades, floating dust specks, wind flow streaks and wind trails (normal and fast), with the debris and flow meshes.
Includes the overview demo scene of the original pack and its wind sound loops.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Wind VFX/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Wind VFX/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The scene res://Vefects/Wind VFX/Demo/Scenes/Wind VFX URP.tscn shows every effect at once.
The demo and overview scenes need the Forward+ or Mobile renderer (their post processing).


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Wind VFX/<path to the effect>.tscn").instantiate()
    add_child(fx)
    fx.global_position = hit_position

All effects loop. "Closer" variants are tuned for effects near the camera, "Extreme" for strong gusts,
"Fast" for faster wind. The demo scene uses Demo/Resources/Post/VFX_URP_Post.gd (a Compositor effect) to reproduce
the bloom, tonemapping and vignette of the original scene; the effects do not need it.
Effects are GPUParticles3D nodes and play automatically when they enter the scene tree.
To play an effect again, call restart() on its GPUParticles3D nodes, or instance the scene again.
The wind sounds of the original pack (SFX/) play in the demo scene from audio nodes; add them to your own
scenes with an AudioStreamPlayer3D.

To play, pause, stop or restart many effects at once, attach Shared/Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  VFX/Particles/                    the wind effects (VFX_Wind_*.tscn)
  VFX/Materials/, VFX/Textures/, VFX/Meshes/   materials (ShaderMaterial; *_Mesh.tres = for regular meshes), textures, leaf / petal / flow meshes
  Shared/Shaders/                  shaders (one .gdshaderinc per shader + one .gdshader per variant)
  Shared/Scripts/                  helper scripts
  SFX/                             wind sound loops and one shots (WAV)
  Demo/Resources/Prefabs/          the effect layout of the overview scene
  Demo/Scenes/                     the overview scene of the pack
  Demo/Resources/                  demo environment (sky, floor, character, lighting, post processing)
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders of Shared/Shaders/ (SH_Vefects_URP_Particles_Colored_01 and _LUT_01 for leaves, petals and grass,
SH_Vefects_URP_Wind_Dust_Specs_01_Unlit, SH_Vefects_URP_Wind_Flows_01_Unlit / _Lit, SH_Vefects_URP_Simple_Particle_01_Unlit).
Each shader is written once in a .gdshaderinc file; the .gdshader files next to it only choose its blend mode and
culling, and the _Mesh versions draw regular meshes (MeshInstance3D) instead of particles.
Duplicate a material and change its colors, color LUT, texture or emission, then assign it to a duplicated
effect scene (Material Override of the GPUParticles3D node). Rotate or scale the effect node to point the wind where
you need it. Each texture slot has a "_sampling" setting (clamp U, clamp V, sRGB) matching the texture it holds.
The Wind_Flows _Lit materials react to scene lights; the _Unlit ones do not.
The particle settings of each effect are in the process material of its GPUParticles3D node
(Inspector > Process Material).


SUPPORT
-------
Join our Discord server: https://discord.gg/VeRbY8kMaD
Questions: info@vefects.com
More info about our products: https://vefects.com/
Instagram: https://www.instagram.com/vefects/
X / Twitter: https://twitter.com/vefects/
LinkedIn: https://www.linkedin.com/company/vefects
YouTube: https://www.youtube.com/channel/UCC8Ookxa2TOdCoKRT4wLcbA/videos

Have fun! :)

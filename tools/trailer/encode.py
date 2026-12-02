# Convertit la bande-annonce filmée par Godot (.avi) en .mp4 (H.264 + son AAC), avec Blender.
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/trailer/encode.py -- <entree.avi> <sortie.mp4>
#
# Blender sait lire et écrire les vidéos : pas besoin d'installer d'autre logiciel.

import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
source = os.path.abspath(argv[0])
target = os.path.abspath(argv[1])

scene = bpy.context.scene
editor = scene.sequence_editor_create()
# (Selon la version de Blender, la liste s'appelle « strips » ou « sequences ».)
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
video = strips.new_movie("Video", source, channel=1, frame_start=1)
strips.new_sound("Son", source, channel=2, frame_start=1)

scene.render.fps = 30
# Les couleurs telles que Godot les a rendues (sans le filtre « cinéma » de Blender).
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.resolution_x = 1920
scene.render.resolution_y = 1080
scene.render.resolution_percentage = 100
scene.frame_start = 1
scene.frame_end = video.frame_final_end - 1

settings = scene.render.image_settings
if hasattr(settings, "media_type"):
    settings.media_type = "VIDEO"
settings.file_format = "FFMPEG"
ffmpeg = scene.render.ffmpeg
ffmpeg.format = "MPEG4"
ffmpeg.codec = "H264"
ffmpeg.constant_rate_factor = "HIGH"
ffmpeg.ffmpeg_preset = "GOOD"
ffmpeg.audio_codec = "AAC"
ffmpeg.audio_bitrate = 192
ffmpeg.audio_channels = "STEREO"
scene.render.filepath = target
scene.render.use_file_extension = False

bpy.ops.render.render(animation=True)
print("ENCODAGE OK :", target, "images :", scene.frame_end)

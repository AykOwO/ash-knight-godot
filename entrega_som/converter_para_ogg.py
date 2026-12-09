"""Converte os .wav gerados por gerar_sons.py em .ogg (Vorbis), ~10x menores, e apaga os .wav.
Uso (na raiz do projeto): python entrega_som/converter_para_ogg.py
Depois abra o Godot (ou rode --import) para gerar os .ogg.import. Loops (música etc.) ficam com loop=true no import."""
import glob, os, subprocess
for w in glob.glob("entrega_som/*/*.wav"):
    o = w[:-4] + ".ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4", o], check=True)
    os.remove(w)
    if os.path.exists(w + ".import"):
        os.remove(w + ".import")
    print(o)

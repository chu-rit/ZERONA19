from PIL import Image
import os

outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
bg = Image.open(os.path.join(outdir, "doorbg_00001_.png")).convert("RGBA")

def key_magenta(img):
    img = img.convert("RGB")
    px = img.load()
    w, h = img.size
    out = Image.new("RGBA", img.size)
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if r > 150 and b > 150 and g < 90:
                op[x, y] = (0, 0, 0, 0)
            elif (r + b) / 2 - g > 70 and g < 120 and r > 100 and b > 100:
                # edge fringe: mostly magenta blend — drop it too
                op[x, y] = (0, 0, 0, 0)
            else:
                op[x, y] = (r, g, b, 255)
    return out

report = []
for gender in ("male", "female"):
    for i in range(1, 13):
        prefix = "%s%d" % (gender[0], i)
        matches = [f for f in os.listdir(outdir) if f.startswith("cut_" + prefix + "_")]
        if not matches:
            report.append((prefix, "MISSING"))
            continue
        img = Image.open(os.path.join(outdir, sorted(matches)[0]))
        cut = key_magenta(img)
        canvas = bg.copy()
        canvas.alpha_composite(cut)
        dest = os.path.join(r"C:\Work\ZERONA19\assets\portraits", "portrait-%s-%d.png" % (gender, i))
        canvas.convert("RGB").save(dest)
        # godot copy
        canvas.convert("RGB").save(os.path.join(r"C:\Work\ZERONA19\godot\assets\portraits", "portrait-%s-%d.png" % (gender, i)))
        report.append((prefix, "ok"))
print(len([r for r in report if r[1] == "ok"]), "composited,", [r for r in report if r[1] != "ok"] or "no missing")

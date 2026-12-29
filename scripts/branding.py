"""Optional regeneration with Pillow on Windows."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
web = root / 'apps/ipad_app/web'
res = root / 'apps/tv_app/android/app/src/main/res'
navy, white, orange = '#092742', '#FEFFFA', '#D23A00'
logo = Image.new('RGB', (1000, 1000), navy)
draw = ImageDraw.Draw(logo)
draw.arc((165,165,835,835), -30,300, white,66)
draw.arc((300,300,700,700), -30,300, orange,60)
draw.ellipse((439,439,561,561), white)
draw.polygon([(480,520),(690,205),(870,130),(795,310)], orange)
for path in [web/'favicon.png', *web.glob('icons/*.png'), *res.glob('mipmap-*/ic_launcher.png')]:
    with Image.open(path) as old:
        size = old.size
    logo.resize(size, Image.Resampling.LANCZOS).save(path)
banner = Image.new('RGB',(960,540),navy)
banner.paste(logo.resize((300,300)), (41,120))
ImageDraw.Draw(banner).text((350,260),'DARTEX', white, ImageFont.truetype('arialbd.ttf',130),anchor='lm')
folder = res/'drawable-xhdpi'
folder.mkdir(exist_ok=True)
banner.resize((320,180), Image.Resampling.LANCZOS).save(folder/'banner.png')

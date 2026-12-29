from PIL import Image;import sys
fs=[f'out_{n}.png' for n in sys.argv[2:]]
W=Image.new('RGB',(1600,((len(fs)+1)//2)*480))
for i,f in enumerate(fs):W.paste(Image.open(f).resize((800,480)),((i%2)*800,(i//2)*480))
W.save(sys.argv[1])

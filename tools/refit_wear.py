import json
from PIL import Image
W,H=433,1100
P='assets/content/gifts.json'
d=json.load(open(P))
def fit(img,x,y,w):
    im=Image.open('assets/'+img); h=w*W/im.width*im.height/H
    return [round(x,4),round(y,4),round(w,4),round(h,4)]
L=lambda img,x,y,w,**k: dict(img=img,fit=fit(img,x,y,w),**k)
NEW={
 'hat': {'layers':[L('images/gifts/hat_worn.png',0.14,-0.035,0.74)]},
 'sunglasses': {'layers':[L('images/gifts/sunglasses_worn.png',0.235,0.168,0.58)]},
 'crown': {'hides':['hat'],'layers':[L('images/gifts/crown_worn.png',0.16,-0.06,0.72)]},
 'cape': {'layers':[L('images/gifts/cape_back.png',-0.07,0.325,1.16,back=True),L('images/gifts/cape_knot.png',0.37,0.302,0.31)]},
 'shoes': {'layers':[L('images/gifts/shoe_front_worn.png',0.13,0.885,0.31),L('images/gifts/shoe_back_worn.png',0.53,0.885,0.37)]},
 'trophy': {'layers':[L('images/gifts/trophy_hand.png',0.70,0.455,0.42)]},
 'flashlight': {'layers':[L('images/gifts/flashlight_beam.png',0.40,0.655,0.37),L('images/gifts/flashlight_hand.png',0.70,0.598,0.30)],'busy':'trophy','altLayers':[L('images/gifts/flashlight_clip.png',0.275,0.465,0.08)]},
 'bottle': {'x':0.10,'y':0.53,'w':0.28,'r':-0.1},
 'watch': {'x':0.105,'y':0.575,'w':0.16,'r':0.0},
 'binoculars': {'x':0.53,'y':0.53,'w':0.4,'r':0,'strap':True},
 'medal': {'x':0.37,'y':0.43,'w':0.22},
 'wristband': {'x':0.875,'y':0.57,'w':0.15,'r':0.0},
}
for g in d['gifts']:
    if g['id'] in NEW: g['wear']=NEW[g['id']]
s=json.dumps(d,ensure_ascii=False,indent=1)
open(P,'w').write(s+('\n' if not s.endswith('\n') else ''))

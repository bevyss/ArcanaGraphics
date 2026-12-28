"use strict";
const el=id=>document.getElementById(id);
const {controls,profiles,looks,order}=config;
const canvas=(w,h)=>Object.assign(document.createElement('canvas'),{width:w,height:h});
const context=c=>c.getContext('2d',{willReadFrequently:true});
const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x));
const smooth=(a,b,x)=>{let t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
const linear=x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4;
const encode=x=>x<=.0031308?x*12.92:1.055*x**(1/2.4)-.055;
const decode=Array.from({length:256},(_,i)=>linear(i/255));
const luma=(r,g,b)=>.2126*r+.7152*g+.0722*b;
let lut,original,depthMap,params,baseline,source,result,split=.5,scheduled,w,h;
const output=canvas(1,1);
function lookup(r,g,b,ch){
    const x=r*15,y=g*15,z=b*15,i=Math.floor(x),j=Math.floor(y),k=Math.floor(z);
    const start=((params.Look*16+j)*256+k*16+i)*4+ch;
    const dx=i===15?0:4,dy=j===15?0:1024;
    function plane(p){
        let a=lut[p]+(lut[p+dx]-lut[p])*(x-i);
        let b=lut[p+dy]+(lut[p+dy+dx]-lut[p+dy])*(x-i);
        return a+(b-a)*(y-j);
    }
    const a=plane(start);
    return (a+(plane(start+(k===15?0:64))-a)*(z-k))/255;
}
function color(rgb){
    const p=params;
    const skin=smooth(.01,.11,rgb[0]-rgb[2])*smooth(0,.06,rgb[1]-rgb[2])*(1-smooth(.22,.5,rgb[0]-rgb[1]))*p.SkinProtect;
    for(let k=0;k<3;k++){
        let x=linear(rgb[k])*2**p.Exposure*(1+.12*[p.Temperature,-p.Tint,-p.Temperature][k]);
        x+=p.Lift*(1-clamp(x))**2;
        let s=Math.max(0,x-.72);
        x+=p.RollOff*(s/(1+s/.28)-s);
        rgb[k]=clamp((encode(clamp(x))-.45)*p.Contrast+.45);
    }
    const y=luma(...rgb),sat=p.Saturation+p.Vibrance*(1-Math.max(...rgb)+Math.min(...rgb));
    const styled=rgb.map(c=>clamp(y+sat*(c-y)));
    for(let k=0;k<3;k++){
        const c=styled[k];
        rgb[k]=255*((c+(lookup(...styled,k)-c)*p.LookMix)*(1-skin)+skin*rgb[k]);
    }
}
// Reduced linear bright-pass, two separable tent approximations via Canvas blur.
function bloom(input){
    const p=params,half=canvas(Math.ceil(w/2),Math.ceil(h/2)),ctx=context(half);
    const image=ctx.createImageData(half.width,half.height);
    for(let y=0;y<h;y+=2)for(let x=0;x<w;x+=2){
        const i=(y*w+x)*4,j=(y/2*half.width+x/2)*4;
        const sum=[0,0,0];
        for(let dy=0;dy<=1;dy++)for(let dx=0;dx<=1;dx++){
            const a=i+4*((y+dy<h?dy*w:0)+(x+dx<w?dx:0));
            const v=luma(input[a],input[a+1],input[a+2]);
            const t=clamp(v-p.Threshold+p.Knee,0,2*p.Knee);
            const f=Math.max(v-p.Threshold,t*t/(4*p.Knee))/Math.max(v,.0001);
            for(let k=0;k<3;k++)sum[k]+=input[a+k]*f;
        }
        for(let k=0;k<3;k++)image.data[j+k]=sum[k]*63.75;
        image.data[j+3]=255;
    }
    ctx.putImageData(image,0,0);
    const target=context(canvas(w,h));
    target.globalCompositeOperation='lighter';
    for(let [scale,mix] of [[1.5,.33],[p.BloomRadius*.8,.67]]){
        target.globalAlpha=mix;target.filter='blur('+scale+'px)';
        target.drawImage(half,0,0,w,h);
    }
    return target.getImageData(0,0,w,h).data;
}
function render(){
    if(!source)return;
    const p=params,n=w*h*4,buf=new Float32Array(n),data=source.data;
    const out=context(output).createImageData(w,h),dst=out.data;
    const fog=[.34+.12*p.FogWarmth,.405+.02*p.FogWarmth,.48-.11*p.FogWarmth];
    for(let i=0;i<n;i+=4){
        const f=depthMap?.data ? .65*(1-Math.exp(-p.FogDensity*Math.max(0,depthMap.data[i]/255*180-p.FogStart))) : 0;
        for(let k=0;k<3;k++)buf[i+k]=decode[data[i+k]]*(1-f)+fog[k]*f;
    }
    const glow=p.Bloom?bloom(buf):null,rgb=[0,0,0];
    for(let i=0;i<n;i+=4){
        for(let k=0;k<3;k++){
            let c=buf[i+k];
            rgb[k]=encode(c+(1-c)*p.Bloom*(glow?glow[i+k]/255:0));
        }
        color(rgb);
        for(let k=0;k<3;k++)buf[i+k]=rgb[k];
    }
    const low=[],high=[],diff=[];
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
        const i=(y*w+x)*4;
        let range=0;
        for(let k=0;k<3;k++){
            const j=i+k,a=buf[x?j-4:j],b=buf[x<w-1?j+4:j],c=buf[y?j-w*4:j],d=buf[y<h-1?j+w*4:j];
            low[k]=Math.min(buf[j],a,b,c,d);high[k]=Math.max(buf[j],a,b,c,d);
            diff[k]=buf[j]-(a+b+c+d)*.25;
            range+=(high[k]-low[k])*[.2126,.7152,.0722][k]/255;
        }
        const gain=p.Sharpen*smooth(.012,.065,range)*(1-smooth(.22,.65,range));
        const vignette=1-p.Vignette*smooth(.06,.5,((x+.5)/w-.5)**2+((y+.5)/h-.5)**2);
        for(let k=0;k<3;k++)dst[i+k]=clamp(buf[i+k]+gain*diff[k],low[k],high[k])*vignette;
        dst[i+3]=255;
    }
    result=out;context(output).putImageData(out,0,0);
    draw();scopes(dst);
    el('message').textContent=depthMap?'Derinlik • sis etkin':'SDR • renk önizlemesi';
}
function scopes(d){
    const bins=new Uint32Array(256),waves=new Uint32Array(384*94);
    let clipped=0;
    for(let i=0;i<d.length;i+=4){
        bins[Math.round(luma(d[i],d[i+1],d[i+2]))]++;
        clipped+=Math.max(d[i],d[i+1],d[i+2])===255||Math.max(d[i],d[i+1],d[i+2])===0;
        for(let k=0;k<3;k++)waves[Math.floor((i/4%w)/w*128)+128*k+384*Math.round((255-d[i+k])*93/255)]++;
    }
    el('clip').textContent='0 / 255 sınırında %'+(100*clipped/w/h).toFixed(2);
    let a=context(el('hist')),b=context(el('parade'));
    for(let c of [a,b]){c.fillStyle='#101214';c.fillRect(0,0,384,94)}
    a.fillStyle='#ecc281';
    const top=Math.log1p(Math.max(...bins));
    bins.forEach((v,i)=>a.fillRect(i*1.5,94,1.5,-92*Math.log1p(v)/top));
    waves.forEach((v,i)=>{if(v){
        b.fillStyle=['#ff7966','#74dfa8','#6eabff'][Math.floor(i%384/128)];
        b.globalAlpha=Math.min(1,.14*Math.log1p(v));b.fillRect(i%384,Math.floor(i/384),1,1);
    }});
    b.globalAlpha=1;
}
function draw(){
    const c=context(el('photo'));
    c.putImageData(source,0,0);c.drawImage(output,w*split,0,w*(1-split),h,w*split,0,w*(1-split),h);
    el('line').style.left=split*100+'%';
}
function schedule(){
    clearTimeout(scheduled);el('message').textContent='İşleniyor…';
    scheduled=setTimeout(render,100);
}
function scaled(img){
    const c=context(canvas(w,h));c.drawImage(img,0,0,w,h);return c.getImageData(0,0,w,h);
}
let depthImage;
function resize(){
    let width=Math.min(original.width,+el('size').value||original.width);
    let height=Math.max(1,Math.round(original.height*width/original.width));
    if(width*height>12000000||width>16384||height>16384){el('message').textContent='12 MP sınırı aşıldı';return}
    w=width;h=height;source=scaled(original);depthMap=depthImage&&scaled(depthImage);
    for(let c of [output,el('photo')]){c.width=w;c.height=h}
    el('meta').textContent=w+' × '+h+' px';schedule();
}
function chart(){
    const c=context(canvas(1920,1080));
    const grad=c.createLinearGradient(0,0,1920,0);
    grad.addColorStop(0,'#020304');grad.addColorStop(1,'white');
    c.fillStyle=grad;c.fillRect(0,0,1920,1080);
    const colors=['#172538','#304453','#516959','#827465','#ae725b','#e3ad85','#f5d69b','#fff8df'];
    colors.forEach((color,i)=>{c.fillStyle=color;c.fillRect(i*240,0,240,490)});
    c.fillStyle='#141921';c.fillRect(0,720,1920,360);
    for(let i=0;i<8;i++){
        c.fillStyle=colors[7-i];c.beginPath();c.arc(i*240+120,900,70,0,Math.PI*2);c.fill();
        c.fillStyle='white';c.fillRect(i*240+120,800,2**(i%5),200);
    }
    original=c.canvas;depthImage=null;resize();
}
function setup(p){
    baseline={...p};params={...p};el('knobs').replaceChildren();
    for(let [name,keys] of Object.entries({'Renk & ton':'Exposure Temperature Tint Contrast Saturation Vibrance Lift RollOff SkinProtect Look LookMix','Işık':'Bloom Threshold Knee BloomRadius','Detay':'Sharpen Vignette','Derinlik • sis':'FogDensity FogStart FogWarmth'})){
        let title=document.createElement('h3');title.textContent=name;el('knobs').append(title);
        for(let k of keys.split(' ')){
            const label=document.createElement('label');label.className='control';label.textContent=k;
            const [,min,max]=controls[k],out=document.createElement('output');
            const input=document.createElement(k==='Look'?'select':'input');
            if(k==='Look')looks.forEach((s,i)=>input.add(new Option(s,i)));
            else Object.assign(input,{type:'range',min,max,step:max<.1?.0005:.01});
            input.value=p[k];out.value=p[k];input.id=k;
            input.oninput=()=>{out.value=params[k]=+input.value;schedule()};
            label.append(input,out);el('knobs').append(label);
        }
    }
    if(source)schedule();
}
function download(url,name){const a=document.createElement('a');a.href=url;a.download=name;a.click()}
function ini(){
    const enabled=order.filter((v,i)=>[3,4].includes(i)||i===1&&params.Bloom||i===0||i===2&&lens);
    return 'Techniques='+enabled.join(',')+'\nTechniqueSorting='+[...order.slice(0,3),order[5],order[3],order[4],order[6]].join(',')+'\nKeyArcanaADOF@Arcana.fx=118,0,0,0\n\n[Arcana.fx]\n'+
        Object.entries({...params,DepthReady:0}).map(([k,v])=>k+'='+v).join('\n')+'\n';
}
function parse(text){
    let lines=text.split(/^\[Arcana\.fx\]\s*$/mi)[1];
    if(!lines)throw Error('Arcana.fx bölümü eksik');
    const p={...profiles.Balanced};
    for(const line of lines.split(/\r?\n/)){
        if(line.trim().startsWith('['))break;
        const [key,v]=line.trim().split('=');
        if(!Object.hasOwn(controls,key))continue;
        const [,min,max,type]=controls[key],value=Number(v);
        if(!v||!Number.isFinite(value)||value<min||value>max||type!=='float'&&!Number.isInteger(value))throw Error('Geçersiz değer • '+key);
        p[key]=value;
    }
    p.DepthReady=0;return p;
}
let lens=false;
const preset=el('preset');
for(const name of Object.keys(profiles))preset.add(new Option(name.replaceAll('_',' '),name));
preset.onchange=()=>{lens=/^(Photography|Cinematic|Camera_(?!Gameplay))/.test(preset.value);setup(profiles[preset.value])};
el('undo').onclick=()=>setup(baseline);
el('size').onchange=resize;el('reset').onclick=chart;
el('clear').onclick=()=>{depthImage=null;resize()};
el('save').onclick=()=>{clearTimeout(scheduled);render();download(output.toDataURL(),'Arcana.png')};
el('export').onclick=()=>download('data:text/plain;charset=utf-8,'+encodeURIComponent(ini()),'Arcana_Custom.ini');
for(let id of ['open','depth','import'])el(id).onchange=async e=>{
    const file=e.target.files[0];e.target.value='';if(!file)return;
    try{
        if(id==='import'){
            const text=await file.text(),p=parse(text);
            lens=/^Techniques=.*ArcanaADOF/m.test(text);
            preset.selectedIndex=-1;setup(p);return;
        }
        const img=await createImageBitmap(file);
        if(id==='depth'){
            if(img.width!==original.width||img.height!==original.height)throw Error('Boyutlar eşleşmiyor');
            depthImage=img;
        }else{original=img;depthImage=null}
        resize();
    }catch(err){el('message').textContent=err.message}
};
const stage=el('stage');
stage.onpointerdown=e=>{stage.setPointerCapture(e.pointerId);stage.onpointermove(e)};
stage.onpointermove=e=>{
    if(!result)return;
    const rect=stage.getBoundingClientRect(),x=clamp((e.clientX-rect.left)/rect.width),y=clamp((e.clientY-rect.top)/rect.height);
    if(e.buttons){split=x;draw()}
    const i=4*(Math.min(h-1,Math.floor(y*h))*w+Math.min(w-1,Math.floor(x*w)));
    const c=result.data.slice(i,i+3);
    el('probe').textContent='RGB '+c.join('  ')+'   •   Y '+luma(...Array.from(c,v=>decode[v])).toFixed(3);
};
const atlas=new Image();
atlas.onload=()=>{w=256;h=160;lut=scaled(atlas).data;preset.value='Balanced';preset.onchange();chart()};
atlas.src=atlasURL;
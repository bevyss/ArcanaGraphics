window.addEventListener("load",()=>{
    clearTimeout(scheduled);
    function check(ok,name){if(!ok)throw Error(name)}
    try{
        check(lut.length===256*160*4,"atlas");
        original=canvas(96,54);
        let ctx=context(original);
        ctx.fillStyle="#684c3c";ctx.fillRect(0,0,96,54);
        ctx.fillStyle="white";ctx.fillRect(44,20,8,8);
        resize();clearTimeout(scheduled);
        for(let name of Object.keys(profiles)){
            params={...profiles[name]};render();
            check(result.data[3]===255&&result.data[0]>0,name);
            check(parse(ini()).Look===params.Look,"round trip");
        }
        params={...profiles.Balanced,Look:9};
        check(Math.abs(lookup(.23,.45,.91,2)-.91)<1e-6,"identity");
        let bad=false;try{parse("[Arcana.fx]\nExposure=NaN")}catch(e){bad=true}
        check(bad,"invalid input");
        params.Bloom=0;render();const before=result.data[(23*96+43)*4];
        params.Bloom=1;render();check(result.data[(23*96+43)*4]>before,"bloom");
        const v=result.data[0];depthMap=source;params.FogDensity=.03;render();
        check(result.data[0]!==v,"depth");
        check(output.toDataURL().startsWith('data:image/png'),'export');
        document.body.textContent="LAB_OK";
    }catch(e){document.body.textContent='FAIL '+e.stack}
});
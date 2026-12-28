// ARCANA 0.1.0-alpha | SDR
#if BUFFER_COLOR_SPACE > 1
#error ARCANA requires SDR. Disable HDR before loading.
#endif
#include "core/Controls.fxh"
#include "core/ArcanaCommon.fxh"
#include "core/ArcanaDepth.fxh"
#include "lighting/ArcanaLighting.fxh"
#include "wetness/ArcanaWetSurfaces.fxh"
#include "reflections/ArcanaReflections.fxh"
#include "atmosphere/ArcanaAtmosphere.fxh"
#include "lighting/ArcanaSurface.fxh"
#include "postprocess/ArcanaBloom.fxh"
#include "color/ArcanaColor.fxh"
#include "camera/ArcanaADOF.fxh"
#include "postprocess/ArcanaDetail.fxh"
#include "color/ArcanaAdaptation.fxh"
#include "debug/ArcanaDebug.fxh"
technique ArcanaSurface {pass {VertexShader=Fullscreen;PixelShader=SurfacePS;}}
technique ArcanaBloom {
    pass {VertexShader=Fullscreen;PixelShader=ExtractPS;RenderTarget=ArcanaHalf;}
    pass {VertexShader=Fullscreen;PixelShader=SpreadPS;RenderTarget=ArcanaQuarter;}
    pass {VertexShader=Fullscreen;PixelShader=BloomPS;}
}
technique ArcanaADOF {
    pass {VertexShader=Fullscreen;PixelShader=FocusPS;RenderTarget=ArcanaFocus;}
    pass {VertexShader=Fullscreen;PixelShader=RememberPS;RenderTarget=ArcanaPrevious;}
    pass {VertexShader=Fullscreen;PixelShader=LensPS;}
}
technique ArcanaColor {pass {VertexShader=Fullscreen;PixelShader=ColorPS;}}
technique ArcanaDetail {pass {VertexShader=Fullscreen;PixelShader=DetailPS;}}
technique ArcanaAdapt {
    pass {VertexShader=Fullscreen;PixelShader=MeterPS;RenderTarget=ArcanaMeter;}
    pass {VertexShader=Fullscreen;PixelShader=HistoryPS;RenderTarget=ArcanaHistory;}
    pass {VertexShader=Fullscreen;PixelShader=AdaptPS;}
}
technique ArcanaDebug {pass {VertexShader=Fullscreen;PixelShader=DebugPS;}}
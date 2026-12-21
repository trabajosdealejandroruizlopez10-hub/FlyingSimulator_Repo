Shader "Custom/URP/HeightFogVolumetric"
{
    Properties
    {
        [Header(Volumen)]
        _GroundY        ("Altura del suelo (Y mundo)", Float) = 0
        _FogHeight      ("Altura de la niebla", Float) = 6
        _Density        ("Densidad a ras de suelo (por metro)", Range(0, 0.5)) = 0.08
        _HeightFalloff  ("Caida con la altura", Range(0.1, 8)) = 3
        _MaxDistance    ("Distancia maxima de calculo", Float) = 600

        [Header(Color)]
        [KeywordEnum(Solid, Gradient, Ramp)] _ColorMode ("Modo de color", Float) = 1
        [KeywordEnum(Height, Distance)] _GradientAxis ("Eje del degradado", Float) = 0
        _ColorA         ("Color A (abajo / cerca)", Color) = (0.62, 0.68, 0.80, 1)
        _ColorB         ("Color B (arriba / lejos)", Color) = (0.88, 0.90, 0.98, 1)
        [NoScaleOffset] _RampTex ("Rampa de degradado (modo Ramp)", 2D) = "white" {}
        _DistStart      ("Degradado: distancia inicio", Float) = 30
        _DistEnd        ("Degradado: distancia fin", Float) = 300

        [Header(Luz)]
        _ScatterIntensity ("Brillo hacia el sol", Range(0, 4)) = 0.6
        _ScatterPower     ("Concentracion del brillo", Range(1, 64)) = 8

        [Header(Ruido volumetrico raymarching)]
        [Toggle(_NOISE_ON)] _UseNoise ("Activar ruido volumetrico", Float) = 0
        _Steps          ("Pasos (calidad / coste)", Range(2, 32)) = 10
        [NoScaleOffset] _NoiseTex ("Textura de ruido (canal R, Wrap Repeat)", 2D) = "gray" {}
        _NoiseScale     ("Escala", Float) = 0.02
        _NoiseStrength  ("Intensidad", Range(0, 1)) = 0.8
        _NoiseShear     ("Desfase por altura (sensacion 3D)", Float) = 0.12
        _NoiseSpeed     ("Viento (XY = XZ mundo)", Vector) = (0.01, 0.005, 0, 0)
    }

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
            "RenderType"     = "Transparent"
            "Queue"          = "Transparent-50"
            "IgnoreProjector"= "True"
        }

        Pass
        {
            Name "HeightFogVolumetric"
            Tags { "LightMode" = "UniversalForward" }

            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest LEqual
            Cull Off

            HLSLPROGRAM
            #pragma vertex   vert
            #pragma fragment frag

            #pragma shader_feature_local_fragment _COLORMODE_SOLID _COLORMODE_GRADIENT _COLORMODE_RAMP
            #pragma shader_feature_local_fragment _GRADIENTAXIS_HEIGHT _GRADIENTAXIS_DISTANCE
            #pragma shader_feature_local_fragment _NOISE_ON

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

            TEXTURE2D(_RampTex);  SAMPLER(sampler_RampTex);
            TEXTURE2D(_NoiseTex); SAMPLER(sampler_NoiseTex);

            CBUFFER_START(UnityPerMaterial)
                float  _GroundY;
                float  _FogHeight;
                float  _Density;
                float  _HeightFalloff;
                float  _MaxDistance;
                half4  _ColorA;
                half4  _ColorB;
                float  _DistStart;
                float  _DistEnd;
                half   _ScatterIntensity;
                half   _ScatterPower;
                float  _Steps;
                float  _NoiseScale;
                float  _NoiseStrength;
                float  _NoiseShear;
                float4 _NoiseSpeed;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float  eyeDepth   : TEXCOORD1;
            };

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                float3 posWS = TransformObjectToWorld(IN.positionOS.xyz);
                posWS.y = _GroundY + _FogHeight;

                OUT.positionWS = posWS;
                OUT.positionCS = TransformWorldToHClip(posWS);
                OUT.eyeDepth   = -TransformWorldToView(posWS).z;
                return OUT;
            }

            half3 FogColor (float g)
            {
                #if defined(_COLORMODE_RAMP)
                    return SAMPLE_TEXTURE2D_LOD(_RampTex, sampler_RampTex, float2(g, 0.5), 0).rgb;
                #elif defined(_COLORMODE_GRADIENT)
                    return lerp(_ColorA.rgb, _ColorB.rgb, g);
                #else
                    return _ColorA.rgb;
                #endif
            }

            float FogIGN (float2 pixel)
            {
                return frac(52.9829189 * frac(dot(pixel, float2(0.06711056, 0.00583715))));
            }

            half4 frag (Varyings IN) : SV_Target
            {
                float2 uv       = GetNormalizedScreenSpaceUV(IN.positionCS);
                float  sceneEye = LinearEyeDepth(SampleSceneDepth(uv), _ZBufferParams);

                float3 viewVec = IN.positionWS - _WorldSpaceCameraPos;
                float  viewLen = length(viewVec);
                float3 dir     = viewVec / viewLen;

                if (dir.y > -1e-4) return half4(0, 0, 0, 0);

                float L = max(0.0, sceneEye / IN.eyeDepth - 1.0) * viewLen;
                L = min(L, _FogHeight / -dir.y);
                L = min(L, _MaxDistance);
                if (L <= 0.0) return half4(0, 0, 0, 0);

                float dist01 = saturate((viewLen + L - _DistStart) / max(_DistEnd - _DistStart, 0.001));
                float expTop = exp(-_HeightFalloff);

                float alpha;
                half3 rgb;

            #if defined(_NOISE_ON)
                int    steps  = max(2, (int)_Steps);
                float  ds     = L / steps;
                float  jitter = FogIGN(IN.positionCS.xy);
                float2 wind   = _Time.y * _NoiseSpeed.xy;

                float  T   = 1.0;
                float3 acc = 0;

                [loop]
                for (int i = 0; i < 32; i++)
                {
                    if (i >= steps || T < 0.01) break;

                    float3 p   = IN.positionWS + dir * ((i + jitter) * ds);
                    float  h01 = saturate((p.y - _GroundY) / _FogHeight);
                    float  rho = _Density * max(0.0, exp(-_HeightFalloff * h01) - expTop);

                    float2 nuv = p.xz * _NoiseScale + p.y * _NoiseShear + wind;
                    half   n   = SAMPLE_TEXTURE2D_LOD(_NoiseTex, sampler_NoiseTex, nuv, 0).r;
                    rho *= max(0.0, 1.0 + (n - 0.5) * 2.0 * _NoiseStrength);

                    float a = 1.0 - exp(-rho * ds);
                    #if defined(_GRADIENTAXIS_DISTANCE)
                        acc += T * a * FogColor(dist01);
                    #else
                        acc += T * a * FogColor(h01);
                    #endif
                    T *= 1.0 - a;
                }

                alpha = 1.0 - T;
                rgb   = acc / max(alpha, 1e-4);

            #else
                float b   = (_HeightFalloff / _FogHeight) * -dir.y;
                float a   = b * L;
                float E   = (a < 1e-3) ? (0.5 * a + a * a / 6.0) : (exp(a) - 1.0 - a) / a;
                float tau = _Density * expTop * L * E;
                alpha = 1.0 - exp(-tau);

                #if defined(_GRADIENTAXIS_DISTANCE)
                    rgb = FogColor(dist01);
                #else
                    rgb = FogColor(1.0 - alpha);
                #endif
            #endif

                half phase = pow(saturate(dot(dir, _MainLightPosition.xyz)), _ScatterPower);
                rgb += _MainLightColor.rgb * (phase * _ScatterIntensity);

                return half4(rgb, saturate(alpha));
            }
            ENDHLSL
        }
    }

    FallBack Off
}

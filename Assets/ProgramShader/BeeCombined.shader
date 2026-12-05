Shader "RTX/BeeCombined"
{
    Properties
    {
        [Header(Original Texture)]
        _BaseMap ("Bee Texture", 2D) = "white" {}
        _BaseColor ("Base Colour", Color) = (1,1,1,1)

        [Header(Vertex Displacement)]
        _Amplitude ("Wobble Strength", Range(0,0.2)) = 0.005
        _Frequency ("Wobble Frequency", Range(0,100)) = 20
        _Speed ("Wobble Speed", Range(0,10)) = 3

        [Header(Fresnel)]
        [HDR] _FresnelColor ("Fresnel Colour", Color) = (0,1,1,1)
        _FresnelPower ("Fresnel Power", Range(0.1,10)) = 2
        _MinGlow ("Minimum Glow", Range(0,30)) = 2
        _MaxGlow ("Maximum Glow", Range(0,30)) = 20
        _GlowSpeed ("Glow Speed", Range(0,10)) = 2
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque"
            "RenderPipeline" = "UniversalPipeline"
        }

        Pass
        {
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            TEXTURE2D(_BaseMap);
            SAMPLER(sampler_BaseMap);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;
                float4 _BaseColor;

                float _Amplitude;
                float _Frequency;
                float _Speed;

                float4 _FresnelColor;
                float _FresnelPower;
                float _MinGlow;
                float _MaxGlow;
                float _GlowSpeed;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float3 positionWS : TEXCOORD2;
            };

            // VERTEX SHADER

            Varyings vert(Attributes input)
            {
                Varyings output;

                float3 position = input.positionOS.xyz;

                // 1. Vertex displacement

                float phase =
                    position.x * _Frequency +
                    _Time.y * _Speed;

                float wave = sin(phase);

                position.y += wave * _Amplitude;

                // 2. Adjust normals to follow the displacement

                float slope =
                    _Amplitude * _Frequency * cos(phase);

                float3 normal = input.normalOS;

                normal.x -= slope * normal.y;

                // 3. Transform displaced vertex positions

                output.positionCS =
                    TransformObjectToHClip(position);

                output.positionWS =
                    TransformObjectToWorld(position);

                // 4. Transform adjusted normals

                output.normalWS =
                    TransformObjectToWorldNormal(normal);

                // 5. Preserve original texture coordinates

                output.uv =
                    TRANSFORM_TEX(input.uv, _BaseMap);

                return output;
            }

            // FRAGMENT SHADER

            half4 frag(Varyings input) : SV_Target
            {
                // 1. Sample original bee texture

                half4 textureColor = SAMPLE_TEXTURE2D(
                    _BaseMap,
                    sampler_BaseMap,
                    input.uv
                );

                float3 normal = normalize(input.normalWS);

                // 2. Calculate basic lighting

                Light mainLight = GetMainLight();

                float diffuse =
                    saturate(dot(normal, mainLight.direction));

                float3 ambient = SampleSH(normal);

                float3 lighting =
                    ambient + diffuse * mainLight.color;

                float3 baseColor =
                    textureColor.rgb *
                    _BaseColor.rgb *
                    lighting;

                // 3. Calculate camera direction

                float3 viewDirection =
                    GetWorldSpaceNormalizeViewDir(input.positionWS);

                // 4. Calculate Fresnel effect

                float fresnel =
                    1.0 - saturate(dot(normal, viewDirection));

                fresnel = pow(fresnel, _FresnelPower);

                // 5. Apply Fresnel colour and intensity

                // Create a smooth pulsating animation
                float pulse = sin(_Time.y * _GlowSpeed) * 0.5 + 0.5;

                // Interpolate between minimum and maximum glow
                float glowIntensity = lerp(_MinGlow, _MaxGlow, pulse);

                // Apply animated Fresnel glow
                float3 fresnelGlow =
                 fresnel *
                 _FresnelColor.rgb *
                 glowIntensity;

                // 6. Combine the original texture and Fresnel

                float3 finalColor =
                    baseColor + fresnelGlow;

                return half4(finalColor, 1.0);
            }

            ENDHLSL
        }
    }
}
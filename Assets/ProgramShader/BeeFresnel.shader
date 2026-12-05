Shader "RTX/BeeFresnel"
{
    Properties
    {
        _BaseMap ("Bee Texture", 2D) = "white" {}
        _BaseColor ("Base Colour", Color) = (1,1,1,1)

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
                float4 _FresnelColor;
                float _FresnelPower;
                float _MinGlow;
                float _MaxGlow;
                float _GlowSpeed;;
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

            // Vertex shader
            Varyings vert(Attributes input)
            {
                Varyings output;

                // Transform vertex positions
                output.positionCS =
                    TransformObjectToHClip(input.positionOS.xyz);

                // Calculate world-space position
                output.positionWS =
                    TransformObjectToWorld(input.positionOS.xyz);

                // Transform normals into world space
                output.normalWS =
                    TransformObjectToWorldNormal(input.normalOS);

                // Preserve original texture coordinates
                output.uv =
                    TRANSFORM_TEX(input.uv, _BaseMap);

                return output;
            }

            // Fragment shader
            half4 frag(Varyings input) : SV_Target
            {
                // Sample original bee texture
                half4 textureColor = SAMPLE_TEXTURE2D(
                    _BaseMap,
                    sampler_BaseMap,
                    input.uv
                );

                float3 normal = normalize(input.normalWS);

                // Calculate direction towards the camera
                float3 viewDirection =
                    GetWorldSpaceNormalizeViewDir(input.positionWS);

                // Calculate Fresnel effect
                float fresnel =
                    1.0 - saturate(dot(normal, viewDirection));

                // Control the thickness of the effect
                fresnel = pow(fresnel, _FresnelPower);

                // Apply Fresnel colour and intensity
               // Create a smooth pulsating animation
                float pulse = sin(_Time.y * _GlowSpeed) * 0.5 + 0.5;

                // Interpolate between minimum and maximum glow
                float glowIntensity = lerp(_MinGlow, _MaxGlow, pulse);

                // Apply animated Fresnel glow
                float3 fresnelGlow =
                  fresnel *
                  _FresnelColor.rgb *
                     glowIntensity;

                // Basic directional lighting
                Light mainLight = GetMainLight();

                float diffuse =
                    saturate(dot(normal, mainLight.direction));

                float3 ambient = SampleSH(normal);

                float3 lighting =
                    ambient + diffuse * mainLight.color;

                // Calculate original bee colour
                float3 baseColor =
                    textureColor.rgb *
                    _BaseColor.rgb *
                    lighting;

                // Add Fresnel glow to the original bee
                float3 finalColor =
                    baseColor + fresnelGlow;

                return half4(finalColor, 1.0);
            }

            ENDHLSL
        }
    }
}
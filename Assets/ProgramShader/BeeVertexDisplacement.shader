Shader "RTX/BeeVertexDisplacement"
{
    Properties
    {
        _BaseMap ("Bee Texture", 2D) = "white" {}
        _BaseColor ("Base Colour", Color) = (1,1,1,1)

        _Amplitude ("Wobble Strength", Range(0, 0.2)) = 0.02
        _Frequency ("Wobble Frequency", Range(0, 100)) = 20
        _Speed ("Wobble Speed", Range(0, 10)) = 3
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
            };

            // Vertex shader
            Varyings vert(Attributes input)
            {
                Varyings output;

                float3 position = input.positionOS.xyz;

                // Calculate an animated sine wave
                float wave = sin(
                    position.x * _Frequency
                    + _Time.y * _Speed
                );

                // Displace vertices vertically
                position.y += wave * _Amplitude;

                // Transform the displaced position
                output.positionCS = TransformObjectToHClip(position);

                // Preserve texture coordinates
                output.uv = TRANSFORM_TEX(input.uv, _BaseMap);

                // Transform normals for lighting
                output.normalWS =
                    TransformObjectToWorldNormal(input.normalOS);

                return output;
            }

            // Fragment shader
            half4 frag(Varyings input) : SV_Target
            {
                // Sample the original bee texture
                half4 textureColor = SAMPLE_TEXTURE2D(
                    _BaseMap,
                    sampler_BaseMap,
                    input.uv
                );

                // Calculate basic directional lighting
                Light mainLight = GetMainLight();

                float3 normal = normalize(input.normalWS);

                float diffuse = saturate(
                    dot(normal, mainLight.direction)
                );

                // Add ambient lighting
                float3 ambient = SampleSH(normal);

                float3 lighting =
                    ambient + diffuse * mainLight.color;

                float3 finalColor =
                    textureColor.rgb * _BaseColor.rgb * lighting;

                return half4(finalColor, 1.0);
            }

            ENDHLSL
        }
    }
}
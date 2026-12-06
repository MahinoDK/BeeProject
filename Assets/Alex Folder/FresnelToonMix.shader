Shader "Custom/FresnelToonMix"
{
    Properties
    {
        [Header(Base Settings)]
        _Color ("Base Color", Color) = (1,1,1,1)
        _MainTex ("Texture", 2D) = "white" {}

        [Header(Toon Settings)]
        _ShadowTint ("Shadow Color", Color) = (0.35,0.25,0.2,1)

        [Header(Fresnel Settings)]
        [HDR] _RimColor ("Rim Color", Color) = (0,0.8,1,1)
        _RimPower ("Rim Power", Range(0.5,8)) = 3
        _RimStrength ("Rim Strength", Range(0,3)) = 1.5
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque"
            "Queue" = "Geometry"
        }

        CGPROGRAM

        #pragma surface surf Toon fullforwardshadows
        #pragma target 3.0

        sampler2D _MainTex;

        fixed4 _Color;
        fixed4 _ShadowTint;

        float4 _RimColor;
        float _RimPower;
        float _RimStrength;

        // Custom Toon Lighting Function
        float4 LightingToon(
            SurfaceOutput s,
            float3 lightDir,
            half3 viewDir,
            float shadowAttenuation
        )
        {
            // Calculate how much the surface faces the light
            float NdotL = dot(s.Normal, lightDir);

            // Create a sharp transition between light and shadow
            float lightIntensity = step(0, NdotL);

            // Calculate shadow color
            float3 shadowColor = s.Albedo * _ShadowTint.rgb;

            // Combine light and shadow colors
            float4 result;

            result.rgb = lerp(
                shadowColor,
                s.Albedo,
                lightIntensity
            );

            // Apply light color and shadows
            result.rgb *= _LightColor0.rgb * shadowAttenuation;

            // Add Fresnel emission
            result.rgb += s.Emission;

            result.a = s.Alpha;

            return result;
        }

        // Data passed to the Surface Shader
        struct Input
        {
            float2 uv_MainTex;
            float3 worldNormal;
            float3 viewDir;
            INTERNAL_DATA
        };

        // Surface Shader
        void surf(Input i, inout SurfaceOutput o)
        {
            // Sample and tint texture
            fixed4 col = tex2D(_MainTex, i.uv_MainTex);
            col *= _Color;

            o.Albedo = col.rgb;
            o.Alpha = col.a;

            // Calculate Fresnel
            float3 normal = normalize(i.worldNormal);
            float3 view = normalize(i.viewDir);

            float fresnel = 1.0 - saturate(dot(normal, view));

            fresnel = pow(fresnel, _RimPower);

            // Apply Fresnel color and strength
            o.Emission = _RimColor.rgb * fresnel * _RimStrength;
        }

        ENDCG
    }

    FallBack "Diffuse"
}

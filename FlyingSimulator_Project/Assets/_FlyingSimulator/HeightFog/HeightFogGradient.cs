using UnityEngine;

[ExecuteAlways]
[RequireComponent(typeof(Renderer))]
public class HeightFogGradient : MonoBehaviour
{
    [Tooltip("Solo se usa con el material en modo de color Ramp.")]
    [SerializeField] private Gradient gradient = new Gradient();
    [SerializeField, Range(8, 256)] private int resolution = 64;

    private static readonly int RampTexId = Shader.PropertyToID("_RampTex");

    private Texture2D ramp;
    private MaterialPropertyBlock mpb;

    private void OnEnable()   => Bake();
    private void OnValidate() => Bake();

    private void OnDestroy()
    {
        if (ramp == null) return;
        if (Application.isPlaying) Destroy(ramp);
        else DestroyImmediate(ramp);
    }

    public void SetGradient(Gradient newGradient)
    {
        gradient = newGradient;
        Bake();
    }

    public void Bake()
    {
        if (ramp == null || ramp.width != resolution)
        {
            if (ramp != null)
            {
                if (Application.isPlaying) Destroy(ramp);
                else DestroyImmediate(ramp);
            }

            ramp = new Texture2D(resolution, 1, TextureFormat.RGBA32, false, false)
            {
                name       = "HeightFogRamp",
                wrapMode   = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear,
                hideFlags  = HideFlags.DontSave
            };
        }

        var pixels = new Color[resolution];
        for (int i = 0; i < resolution; i++)
            pixels[i] = gradient.Evaluate(i / (float)(resolution - 1));

        ramp.SetPixels(pixels);
        ramp.Apply(false, false);

        var rend = GetComponent<Renderer>();
        mpb ??= new MaterialPropertyBlock();
        rend.GetPropertyBlock(mpb);
        mpb.SetTexture(RampTexId, ramp);
        rend.SetPropertyBlock(mpb);
    }
}

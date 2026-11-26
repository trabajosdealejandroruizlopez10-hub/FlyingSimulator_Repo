using UnityEngine;

public class scalePlayer : MonoBehaviour
{
    public GameObject room;
    public Transform center;
    public float ScaleMultiplier;
    private Vector3 initialScale;

    void Awake()
    {
        initialScale = room.transform.localScale;
    }

    void Update()
    {
        float distance = Vector3.Distance(center.position, transform.position);
        room.transform.localScale = initialScale * distance * ScaleMultiplier;
    }
}
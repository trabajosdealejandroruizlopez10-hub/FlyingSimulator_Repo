using UnityEngine;
using UnityEngine.InputSystem;

public class PlayerShooter : MonoBehaviour
{
    public ObjectPooler pooler;
    public Transform firePoint;
    public float fireRate = 0.2f;
    public InputActionReference fireAction;   // Asigna Player/Fire en el Inspector

    float nextShotTime;

    void OnEnable()
    {
        fireAction.action.Enable();
    }

    void OnDisable()
    {
        fireAction.action.Disable();
    }

    void Update()
    {
        // IsPressed() = true mientras se mantiene pulsado
        if (fireAction.action.IsPressed() && Time.time >= nextShotTime)
        {
            nextShotTime = Time.time + fireRate;
            Shoot();
        }
    }

    void Shoot()
    {
        GameObject laser = pooler.GetObject();
        laser.transform.SetPositionAndRotation(firePoint.position, firePoint.rotation);
        laser.SetActive(true);
    }
}
using UnityEngine;
using UnityEngine.InputSystem;

public class PlayerShooter : MonoBehaviour
{
    public ObjectPooler pooler;      
    public Transform firePoint;      
    public float fireRate = 0.2f;    

    float nextShotTime;

    void Update()
    {
        if (IsFirePressed() && Time.time >= nextShotTime)
        {
            nextShotTime = Time.time + fireRate;
            Shoot();
        }
    }

    bool IsFirePressed()
    {
        Gamepad pad = Gamepad.current;
        if (pad != null && (pad.rightTrigger.isPressed || pad.buttonSouth.isPressed))
            return true;               

        // Teclado solo para probar sin mando
        return Keyboard.current != null && Keyboard.current.spaceKey.isPressed;
    }

    void Shoot()
    {
        GameObject laser = pooler.GetObject();
        laser.transform.SetPositionAndRotation(firePoint.position, firePoint.rotation);
        laser.SetActive(true);         
    }
}
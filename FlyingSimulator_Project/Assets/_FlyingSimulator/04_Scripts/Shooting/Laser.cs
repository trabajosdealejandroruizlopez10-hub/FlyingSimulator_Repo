using UnityEngine;

public class Laser : MonoBehaviour
{
    public float shotSpeed = 30f;
    public float lifeTime = 5f;

    Rigidbody rB;

    void Awake()
    {
        rB = GetComponent<Rigidbody>();   
    }

    void OnEnable()                        
    {
        rB.linearVelocity = transform.forward * shotSpeed;
        rB.angularVelocity = Vector3.zero;
        Invoke(nameof(Deactivate), lifeTime);
    }

    void OnDisable()
    {
        CancelInvoke();                  
    }

    void Deactivate()
    {
        gameObject.SetActive(false);      
    }

    void OnTriggerEnter(Collider other)
    {
        if (other.CompareTag("Enemy"))
        {
            Destroy(other.gameObject);  
            Deactivate();
        }
        else if (other.CompareTag("Obstacle"))
        {
            Deactivate();
        }
    }
}


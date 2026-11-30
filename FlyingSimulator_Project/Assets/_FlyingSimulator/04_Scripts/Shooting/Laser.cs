using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class Laser : MonoBehaviour
{
    public float shotSpeed;
    Vector3 direction;

    public Rigidbody rB;

    void Start()
    {
        rB = GetComponent<Rigidbody>();
        direction = transform.forward;
        rB.linearVelocity= direction * shotSpeed;
    }


    private void Update()
    {
        // Destroy the laser after 5 seconds to prevent memory leaks
        Destroy(gameObject, 5f);


    }

    private void OnTriggerEnter(Collider other)
    {
        // Check if the laser hit an enemy
        if (other.CompareTag("Enemy"))
        {
            // Destroy the enemy
            Destroy(other.gameObject);
            // Destroy the laser
            Destroy(gameObject);
        }
    }




}



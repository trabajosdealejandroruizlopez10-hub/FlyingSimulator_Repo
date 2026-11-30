using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class ObjectPooler : MonoBehaviour
{
    public GameObject LaserPrefab;
    public int poolSize;

    List<GameObject> laserPool;

    void Start()
    {
        laserPool = new List<GameObject>();
        for (int i = 0; i < poolSize; i++)
        {
            GameObject laser = (GameObject)Instantiate(LaserPrefab);
            laser.SetActive(false);
            laserPool.Add(laser);
        } 

    }   
    
    public GameObject GetObject()
    {
        foreach (GameObject laser in laserPool)
        {
            if (!laser.activeInHierarchy)
            {
                return laser;
            }
        }

        GameObject newLaser = (GameObject)Instantiate(LaserPrefab);
        newLaser.SetActive(false);
        laserPool.Add(newLaser);
        return newLaser;
    }   


}

using System.Collections.Generic;
using UnityEngine;

public class PathfindingTester : MonoBehaviour
{
    public Transform character;

    public Transform target;

    AStarPathfinder pathfinder;

    CharacterMover mover;

    private void Start()
    {
        pathfinder =
            FindObjectOfType<AStarPathfinder>();

        mover =
            character.GetComponent<CharacterMover>();
    }

    private void Update()
    {
        if (Input.GetMouseButtonDown(0))
        {
            List<Node> path =
                pathfinder.FindPath(
                    character.position,
                    target.position);

            mover.MoveAlongPath(path);
        }
    }
}
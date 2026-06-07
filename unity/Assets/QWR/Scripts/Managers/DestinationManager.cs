using System.Collections.Generic;
using UnityEngine;

public class DestinationManager : MonoBehaviour
{
    public Transform character;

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
            Ray ray =
                Camera.main.ScreenPointToRay(
                    Input.mousePosition);

            if (
                Physics.Raycast(
                    ray,
                    out RaycastHit hit))
            {
                List<Node> path =
                    pathfinder.FindPath(
                        character.position,
                        hit.point);

                mover.MoveAlongPath(path);
            }
        }
    }
}
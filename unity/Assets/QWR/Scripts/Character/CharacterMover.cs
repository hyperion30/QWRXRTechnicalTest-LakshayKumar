using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class CharacterMover : MonoBehaviour
{
    public float moveSpeed = 3f;

    public float movementHeight = 1f;

    List<Node> currentPath;

    Coroutine moveRoutine;

    public void MoveAlongPath(
        List<Node> path)
    {
        currentPath = path;

        if (moveRoutine != null)
        {
            StopCoroutine(moveRoutine);
        }

        moveRoutine =
            StartCoroutine(FollowPath());
    }

    IEnumerator FollowPath()
    {
        if (
            currentPath == null ||
            currentPath.Count == 0)
        {
            yield break;
        }

        foreach (Node node in currentPath)
        {
            Vector3 target =node.WorldPosition +Vector3.up * movementHeight;

            while (
                Vector3.Distance(
                    transform.position,
                    target) > 0.1f)
            {
                transform.position =
                    Vector3.MoveTowards(
                        transform.position,
                        target,
                        moveSpeed *
                        Time.deltaTime);

                yield return null;
            }
        }
    }
}
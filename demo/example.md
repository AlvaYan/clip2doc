# Choosing a baseline

Start with **two models** and compare them on the same holdout set.

## Validation results

| Model | MAE | Fit time |
| --- | --- | --- |
| Ridge | 3.8 | 0.2 s |
| Random forest | 3.1 | 4.7 s |

## Measure the error

```python
def mae(actual, predicted):
    errors = abs(actual - predicted)
    return errors.mean()
```

See the [scikit-learn guide](https://scikit-learn.org/stable/) for more.

from typing import Union


def lowbit(x):
    return x & -x


class BIT:
    def __init__(self, arr: Union[int, list[int]]):
        if isinstance(arr, int):
            self.n = arr
        elif isinstance(arr, list):
            self.n = len(arr)

        self.c = [0] * (self.n + 1)

        if isinstance(arr, list):
            for x in range(1, self.n + 1):
                self.c[x] += arr[x - 1]
                p_x = x + lowbit(x)
                if p_x <= n:
                    self.c[p_x] += self.c[x]

    def add(self, x, val):
        # Use 1-indexed
        # x = x + 1
        while x <= self.n:
            self.c[x] += val
            x += lowbit(x)

    def _pref(self, x):
        # x += 1
        res = 0
        while x > 0:
            res += self.c[x]
            x -= lowbit(x)

        return res

    def get(self, x, y):
        assert x <= y

        return self._pref(y) - self._pref(x - 1)

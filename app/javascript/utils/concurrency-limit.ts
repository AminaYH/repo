export const runLimitedParallelTask = async <T>(
  tasks: Array<() => Promise<T>>,
  limit: number
): Promise<T[]> => {
  const results: Promise<T>[] = [];
  const executing: Promise<void>[] = [];

  for (const task of tasks) {
    const p = task();
    results.push(p);

    const e = p.then(() => {
      const index = executing.indexOf(e);
      if (index >= 0) executing.splice(index, 1);
    });

    executing.push(e);

    if (executing.length >= limit) {
      await Promise.race(executing);
    }
  }

  return Promise.all(results);
};

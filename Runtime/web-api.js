// Shared by the trusted browser and server modules. A frame owns its JS references until
// the synchronous call returns. Nested DOM callbacks get independent frames.
export function bindings(memory) {
  const decoder = new TextDecoder()
  const literals = new Map()
  let frame
  function keep(value) {
    return frame.push(value) - 1
  }
  const imports = {
    literal(ptr, count) {
      const key = ptr + count * 4294967296
      if (!literals.has(key))
        literals.set(
          key,
          decoder.decode(new Uint8Array(memory().buffer, ptr, count)),
        )
      return keep(literals.get(key))
    },
    floats: (ptr, count) =>
      keep(new Float32Array(memory().buffer, ptr, count).slice()),
    number: (value) => keep(value),
    boolean: (value) => keep(!!value),
    object: () => keep({}),
    array: () => keep([]),
    string: (id) => Number(typeof frame[id] === 'string'),
    truth: (id) => Number(!!frame[id]),
    double: (id) => Number(frame[id]),
    equal: (a, b) => Number(frame[a] === frame[b]),
    get: (id, key) => keep(frame[id][frame[key]]),
    set: (id, key, value) => {
      frame[id][frame[key]] = frame[value]
    },
    construct: (name, arg) =>
      keep(
        arg
          ? new globalThis[frame[name]](frame[arg])
          : new globalThis[frame[name]](),
      ),
    call(id, key, a, b, c) {
      const obj = frame[id],
        name = frame[key]
      if (c) return keep(obj[name](frame[a], frame[b], frame[c]))
      if (b) return keep(obj[name](frame[a], frame[b]))
      if (a) return keep(obj[name](frame[a]))
      return keep(obj[name]())
    },
  }
  function run(method, args, numbers) {
    const parent = frame
    frame = [undefined, globalThis, ...args]
    try {
      return frame[method(...numbers)]
    } finally {
      frame = parent
    }
  }
  return { imports, run }
}

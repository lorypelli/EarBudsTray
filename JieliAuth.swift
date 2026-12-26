nonisolated enum JieliAuth {
    private static let key: [UInt8] = [
        0x06, 0x77, 0x5F, 0x87, 0x91, 0x8D, 0xD4, 0x23,
        0x00, 0x5D, 0xF1, 0xD8, 0xCF, 0x0C, 0x14, 0x2B,
    ]
    private static let address: [UInt8] = [0x11, 0x22, 0x33, 0x33, 0x22, 0x11]
    private static let permutation = [8, 11, 12, 15, 2, 1, 6, 5, 10, 9, 14, 13, 0, 7, 4, 3]
    private static let exponential: [UInt8] = (0..<256).map { UInt8(truncatingIfNeeded: power($0)) }
    private static let logarithm: [UInt8] = exponential.enumerated().reduce(
        into: [UInt8](repeating: 0, count: 256)
    ) {
        $0[Int($1.element)] = UInt8($1.offset)
    }

    static func encrypt(_ challenge: [UInt8]) -> [UInt8] {
        let first = rounds(schedule(key), challenge, repeatsInput: false)
        let mixed = zip(first, challenge).map(^)
        let second = mixed.indices.map { address[$0 % address.count] &+ mixed[$0] }
        return rounds(schedule(offsetKey), second, repeatsInput: true)
    }

    private static func power(_ exponent: Int) -> Int {
        (0..<exponent).reduce(1) { value, _ in value * 45 % 257 }
    }

    private static func isMixed(_ index: Int) -> Bool {
        index % 4 == 0 || index % 4 == 3
    }

    private static var offsetKey: [UInt8] {
        let offsets: [UInt8] = [233, 229, 223, 193, 179, 167, 149, 131]
        return key.indices.map { index in
            let offset = offsets[index % 8]
            let adds = index < 8 ? index % 2 == 0 : index % 2 == 1
            return adds ? key[index] &+ offset : key[index] ^ offset
        }
    }

    private static func schedule(_ key: [UInt8]) -> [[UInt8]] {
        var state = key + [key.reduce(0, ^)]
        var keys = [Array(state.prefix(16))]
        for number in 2...17 {
            state = state.map { ($0 << 3) | ($0 >> 5) }
            keys.append(
                (0..<16).map { index in
                    let bias = power(power(17 * number + index + 1))
                    return state[(index + number - 1) % 17] &+ UInt8(truncatingIfNeeded: bias)
                })
        }
        return keys
    }

    private static func addThenXor(_ left: [UInt8], _ right: [UInt8]) -> [UInt8] {
        left.indices.map { isMixed($0) ? left[$0] ^ right[$0] : left[$0] &+ right[$0] }
    }

    private static func xorThenAdd(_ left: [UInt8], _ right: [UInt8]) -> [UInt8] {
        left.indices.map { isMixed($0) ? left[$0] &+ right[$0] : left[$0] ^ right[$0] }
    }

    private static func diffuse(_ input: [UInt8]) -> [UInt8] {
        input.indices.map { index in
            let x = input[index & ~1]
            let y = input[index | 1]
            return index % 2 == 0 ? x &* 2 &+ y : x &+ y
        }
    }

    private static func rounds(_ keys: [[UInt8]], _ input: [UInt8], repeatsInput: Bool) -> [UInt8] {
        var state = input
        for round in 0..<8 {
            if repeatsInput && round == 2 {
                state = addThenXor(state, input)
            }
            state = addThenXor(state, keys[2 * round])
            state = state.indices.map {
                isMixed($0) ? exponential[Int(state[$0])] : logarithm[Int(state[$0])]
            }
            state = xorThenAdd(state, keys[2 * round + 1])
            state = (0..<3).reduce(state) { value, _ in
                let diffused = diffuse(value)
                return permutation.map { diffused[$0] }
            }
            state = diffuse(state)
        }
        return addThenXor(state, keys[16])
    }
}

#pragma once

#if __has_include("synth_only/xls_builtin.h")
#include "synth_only/xls_builtin.h"
#endif
#include "include/ac_compat/ac_int.h"

// =============================================================================
// Lightweight synthesizable FixedPoint template for Google XLS / XLScc
// Fully compatible with ac_fixed<W, I, S> syntax and bit-accurate operations.
// =============================================================================

template <int W, int I, bool S = true>
class FixedPoint {
public:
    using Storage = int;

    static constexpr int kFractionBits = W - I;
    static constexpr int kWordLength = W;
    static constexpr int kIntLength = I;
    static constexpr bool kIsSigned = S;

    Storage raw;

    inline FixedPoint() : raw(0) {}
    inline FixedPoint(const FixedPoint& o) : raw(o.raw) {}
    
    inline static FixedPoint from_raw(Storage r) {
        FixedPoint res;
        res.raw = res.sign_extend_or_mask(r);
        return res;
    }

    inline FixedPoint(int val) {
        raw = sign_extend_or_mask(static_cast<Storage>(val) << kFractionBits);
    }

    inline static Storage sign_extend_or_mask(Storage val) {
        if constexpr (S) {
            constexpr int shift = sizeof(Storage) * 8 - W;
            return (val << shift) >> shift;
        } else {
            constexpr Storage mask = (Storage(1) << W) - 1;
            return val & mask;
        }
    }

    template <int W2, int I2, bool S2>
    inline FixedPoint(const FixedPoint<W2, I2, S2>& o) {
        constexpr int F1 = kFractionBits;
        constexpr int F2 = W2 - I2;
        Storage val = o.raw;
        if constexpr (F1 > F2) {
            val = val << (F1 - F2);
        } else if constexpr (F1 < F2) {
            val = val >> (F2 - F1);
        }
        raw = sign_extend_or_mask(val);
    }

    template <int W2, int I2, bool S2>
    inline FixedPoint& operator+=(const FixedPoint<W2, I2, S2>& o) {
        FixedPoint<W, I, S> conv(o);
        raw = sign_extend_or_mask(raw + conv.raw);
        return *this;
    }

    template <int W2, int I2, bool S2>
    inline auto operator+(const FixedPoint<W2, I2, S2>& o) const {
        constexpr int F1 = kFractionBits;
        constexpr int F2 = W2 - I2;
        constexpr int MaxF = (F1 > F2) ? F1 : F2;
        constexpr int MaxI = ((I > I2) ? I : I2) + 1;
        constexpr int ResW = MaxI + MaxF;
        
        FixedPoint<ResW, MaxI, S || S2> res;
        Storage v1 = raw;
        Storage v2 = o.raw;
        if constexpr (MaxF > F1) v1 = v1 << (MaxF - F1);
        if constexpr (MaxF > F2) v2 = v2 << (MaxF - F2);
        res.raw = FixedPoint<ResW, MaxI, S || S2>::sign_extend_or_mask(v1 + v2);
        return res;
    }

    template <int W2, int I2, bool S2>
    inline auto operator*(const FixedPoint<W2, I2, S2>& o) const {
        constexpr int ResW = W + W2;
        constexpr int ResI = I + I2;
        FixedPoint<ResW, ResI, S || S2> res;
        res.raw = FixedPoint<ResW, ResI, S || S2>::sign_extend_or_mask(raw * o.raw);
        return res;
    }
};

// Algorithmic C (ac_types) compatibility alias
template <int W, int I, bool S = true>
using ac_fixed = FixedPoint<W, I, S>;

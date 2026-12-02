#pragma once

#if __has_include("synth_only/xls_builtin.h")
#include "synth_only/xls_builtin.h"
#endif

// =============================================================================
// Lightweight synthesizable Arbitrary-Precision Integer (ac_int) for XLS / XLScc
// Fully synthesizable C++ template matching Algorithmic C (ac_types) semantics.
// =============================================================================

template <int W, bool S = true>
class ac_int {
public:
    using Storage = int; // 32-bit integer container, optimal for typical HLS widths <= 32

    static constexpr int width = W;
    static constexpr bool sign = S;

    Storage v;

    // Default & Copy Constructors
    inline ac_int() : v(0) {}
    inline ac_int(const ac_int& o) : v(o.v) {}

    // Static helper to sign-extend or mask to W bits
    inline static Storage mask_or_sign_ext(Storage val) {
        if constexpr (W >= 32) {
            return val;
        } else if constexpr (S) {
            constexpr int shift = 32 - W;
            return (val << shift) >> shift;
        } else {
            constexpr Storage mask = (Storage(1) << W) - 1;
            return val & mask;
        }
    }

    // Direct initialization from C++ primitive integers
    inline ac_int(int val) : v(mask_or_sign_ext(static_cast<Storage>(val))) {}
    inline ac_int(unsigned int val) : v(mask_or_sign_ext(static_cast<Storage>(val))) {}
    inline ac_int(long long val) : v(mask_or_sign_ext(static_cast<Storage>(val))) {}

    // Cross-width and cross-sign conversion constructor
    template <int W2, bool S2>
    inline ac_int(const ac_int<W2, S2>& o) : v(mask_or_sign_ext(o.v)) {}

    // Value extractors
    inline int to_int() const { return static_cast<int>(v); }
    inline unsigned int to_uint() const { return static_cast<unsigned int>(mask_or_sign_ext(v)); }
    inline explicit operator int() const { return to_int(); }
    inline explicit operator unsigned int() const { return to_uint(); }

    // Assignment operators
    inline ac_int& operator=(const ac_int& o) {
        v = o.v;
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(o.v);
        return *this;
    }

    inline ac_int& operator=(int val) {
        v = mask_or_sign_ext(val);
        return *this;
    }

    // -------------------------------------------------------------------------
    // Bitwise Operators
    // -------------------------------------------------------------------------
    template <int W2, bool S2>
    inline auto operator&(const ac_int<W2, S2>& o) const {
        constexpr int ResW = (W > W2) ? W : W2;
        constexpr bool ResS = S && S2;
        ac_int<ResW, ResS> res;
        res.v = res.mask_or_sign_ext(v & o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator|(const ac_int<W2, S2>& o) const {
        constexpr int ResW = (W > W2) ? W : W2;
        constexpr bool ResS = S || S2;
        ac_int<ResW, ResS> res;
        res.v = res.mask_or_sign_ext(v | o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator^(const ac_int<W2, S2>& o) const {
        constexpr int ResW = (W > W2) ? W : W2;
        constexpr bool ResS = S || S2;
        ac_int<ResW, ResS> res;
        res.v = res.mask_or_sign_ext(v ^ o.v);
        return res;
    }

    inline ac_int<W, S> operator~() const {
        ac_int<W, S> res;
        res.v = mask_or_sign_ext(~v);
        return res;
    }

    inline ac_int<W, S> operator<<(int shift) const {
        ac_int<W, S> res;
        res.v = mask_or_sign_ext(v << shift);
        return res;
    }

    inline ac_int<W, S> operator>>(int shift) const {
        ac_int<W, S> res;
        res.v = mask_or_sign_ext(v >> shift);
        return res;
    }

    // -------------------------------------------------------------------------
    // Arithmetic Operators
    // -------------------------------------------------------------------------
    inline ac_int<W + 1, true> operator-() const {
        ac_int<W + 1, true> res;
        res.v = res.mask_or_sign_ext(-v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator+(const ac_int<W2, S2>& o) const {
        constexpr int ResW = ((W > W2) ? W : W2) + 1;
        constexpr bool ResS = S || S2;
        ac_int<ResW, ResS> res;
        res.v = res.mask_or_sign_ext(v + o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator-(const ac_int<W2, S2>& o) const {
        constexpr int ResW = ((W > W2) ? W : W2) + 1;
        ac_int<ResW, true> res;
        res.v = res.mask_or_sign_ext(v - o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator*(const ac_int<W2, S2>& o) const {
        constexpr int ResW = W + W2;
        constexpr bool ResS = S || S2;
        ac_int<ResW, ResS> res;
        res.v = res.mask_or_sign_ext(v * o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator/(const ac_int<W2, S2>& o) const {
        ac_int<W, S> res;
        res.v = res.mask_or_sign_ext(v / o.v);
        return res;
    }

    template <int W2, bool S2>
    inline auto operator%(const ac_int<W2, S2>& o) const {
        constexpr int ResW = (W < W2) ? W : W2;
        ac_int<ResW, S> res;
        res.v = res.mask_or_sign_ext(v % o.v);
        return res;
    }

    // Compound assignment operators
    template <int W2, bool S2>
    inline ac_int& operator+=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v + o.v);
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator-=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v - o.v);
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator*=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v * o.v);
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator&=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v & o.v);
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator|=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v | o.v);
        return *this;
    }

    template <int W2, bool S2>
    inline ac_int& operator^=(const ac_int<W2, S2>& o) {
        v = mask_or_sign_ext(v ^ o.v);
        return *this;
    }

    
    // Overloads for primitive int operations
    inline ac_int& operator+=(int val) { return (*this) += ac_int<32, true>(val); }
    inline ac_int& operator-=(int val) { return (*this) -= ac_int<32, true>(val); }
    inline ac_int& operator*=(int val) { return (*this) *= ac_int<32, true>(val); }
    inline ac_int& operator/=(int val) { return (*this) /= ac_int<32, true>(val); }
    inline ac_int& operator%=(int val) { return (*this) %= ac_int<32, true>(val); }
    inline ac_int& operator&=(int val) { return (*this) &= ac_int<32, true>(val); }
    inline ac_int& operator|=(int val) { return (*this) |= ac_int<32, true>(val); }
    inline ac_int& operator^=(int val) { return (*this) ^= ac_int<32, true>(val); }

    inline ac_int& operator<<=(int shift) {
        v = mask_or_sign_ext(v << shift);
        return *this;
    }

    inline ac_int& operator>>=(int shift) {
        v = mask_or_sign_ext(v >> shift);
        return *this;
    }

    inline ac_int& operator++() {
        v = mask_or_sign_ext(v + 1);
        return *this;
    }

    inline ac_int operator++(int) {
        ac_int tmp = *this;
        v = mask_or_sign_ext(v + 1);
        return tmp;
    }

    inline ac_int& operator--() {
        v = mask_or_sign_ext(v - 1);
        return *this;
    }

    inline ac_int operator--(int) {
        ac_int tmp = *this;
        v = mask_or_sign_ext(v - 1);
        return tmp;
    }

    // -------------------------------------------------------------------------
    // Comparison Operators
    // -------------------------------------------------------------------------
    template <int W2, bool S2>
    inline bool operator==(const ac_int<W2, S2>& o) const { return v == o.v; }

    template <int W2, bool S2>
    inline bool operator!=(const ac_int<W2, S2>& o) const { return v != o.v; }

    template <int W2, bool S2>
    inline bool operator<(const ac_int<W2, S2>& o) const { return v < o.v; }

    template <int W2, bool S2>
    inline bool operator<=(const ac_int<W2, S2>& o) const { return v <= o.v; }

    template <int W2, bool S2>
    inline bool operator>(const ac_int<W2, S2>& o) const { return v > o.v; }

    template <int W2, bool S2>
    inline bool operator>=(const ac_int<W2, S2>& o) const { return v >= o.v; }

    // -------------------------------------------------------------------------
    // Bit Selection & Slicing Helpers
    // -------------------------------------------------------------------------
    // Bit read helper
    inline bool operator[](int idx) const {
        return (v >> idx) & 1;
    }

    // Slicing: slc<Width>(offset)
    template <int Width>
    inline ac_int<Width, false> slc(int offset) const {
        Storage mask = (Width >= 32) ? ~0 : ((Storage(1) << Width) - 1);
        return ac_int<Width, false>((v >> offset) & mask);
    }

    // Set slice
    template <int Width, bool S2>
    inline void set_slc(int offset, const ac_int<Width, S2>& slc_val) {
        Storage mask = (Width >= 32) ? ~0 : ((Storage(1) << Width) - 1);
        v = mask_or_sign_ext((v & ~(mask << offset)) | ((slc_val.v & mask) << offset));
    }
};

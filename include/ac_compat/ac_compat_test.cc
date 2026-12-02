// =============================================================================
// C++ Unit Tests for ac_int and ac_fixed
// Validates bit-accurate operations, arithmetic, bit manipulation, and conversions.
// =============================================================================

#include <iostream>
#include <iomanip>
#include <cstdlib>
#include <cassert>

#include "include/ac_compat/ac_int.h"
#include "include/ac_compat/ac_fixed.h"

// Simple lightweight test assertion macro with diagnostic output
static int g_test_count = 0;
static int g_pass_count = 0;
static int g_fail_count = 0;

#define TEST_ASSERT(cond, msg) do { \
    g_test_count++; \
    if (cond) { \
        g_pass_count++; \
    } else { \
        g_fail_count++; \
        std::cerr << "[FAIL] Line " << __LINE__ << ": " << msg << std::endl; \
    } \
} while(0)

#define TEST_ASSERT_EQ(actual, expected, msg) do { \
    g_test_count++; \
    if ((actual) == (expected)) { \
        g_pass_count++; \
    } else { \
        g_fail_count++; \
        std::cerr << "[FAIL] Line " << __LINE__ << ": " << msg \
                  << " (Expected: " << (expected) << ", Got: " << (actual) << ")" << std::endl; \
    } \
} while(0)

// =============================================================================
// 1. ac_int Test Cases
// =============================================================================

void test_ac_int_basics_and_sign_ext() {
    std::cout << "--- Running: test_ac_int_basics_and_sign_ext ---" << std::endl;

    // Unsigned 5-bit int (range 0..31)
    ac_int<5, false> u5 = 20;
    TEST_ASSERT_EQ(u5.to_int(), 20, "Unsigned 5-bit direct init");
    
    // Overflow / masking check for unsigned: 35 & 0x1F = 3
    ac_int<5, false> u5_ovf = 35;
    TEST_ASSERT_EQ(u5_ovf.to_int(), 3, "Unsigned 5-bit masking on overflow");

    // Signed 5-bit int (range -16..15)
    ac_int<5, true> s5_pos = 10;
    TEST_ASSERT_EQ(s5_pos.to_int(), 10, "Signed 5-bit positive");

    ac_int<5, true> s5_neg = -10;
    TEST_ASSERT_EQ(s5_neg.to_int(), -10, "Signed 5-bit negative");

    // Sign extension from raw hex (e.g., 0x1F in 5-bit signed is -1)
    ac_int<5, true> s5_neg1 = 0x1F;
    TEST_ASSERT_EQ(s5_neg1.to_int(), -1, "Signed 5-bit sign extension from 0x1F");

    // 10-bit signed sign extension: 0x380 is -128
    ac_int<10, true> s10_neg = 0x380;
    TEST_ASSERT_EQ(s10_neg.to_int(), -128, "Signed 10-bit sign extension from 0x380");

    // Cross-width conversion: widening
    ac_int<10, true> s10 = s5_neg;
    TEST_ASSERT_EQ(s10.to_int(), -10, "Widening signed conversion keeps negative value");

    // Cross-width conversion: narrowing (truncates with sign extension)
    ac_int<12, true> s12 = -300;
    ac_int<8, true> s8 = s12; // -300 & 0xFF = 0xD4 -> signed 8-bit is -44
    TEST_ASSERT_EQ(s8.to_int(), static_cast<int>(static_cast<signed char>(-300 & 0xFF)), "Narrowing signed conversion");
}

void test_ac_int_arithmetic() {
    std::cout << "--- Running: test_ac_int_arithmetic ---" << std::endl;

    ac_int<8, true> a = 50;
    ac_int<8, true> b = 30;

    // Addition with width expansion: 8-bit + 8-bit -> 9-bit
    auto sum = a + b;
    static_assert(decltype(sum)::width == 9, "Sum width should be 9");
    TEST_ASSERT_EQ(sum.to_int(), 80, "8-bit + 8-bit sum");

    // Subtraction
    auto diff = a - b;
    TEST_ASSERT_EQ(diff.to_int(), 20, "8-bit - 8-bit diff");

    // Negative subtraction: b - a = -20
    auto neg_diff = b - a;
    TEST_ASSERT_EQ(neg_diff.to_int(), -20, "8-bit - 8-bit negative diff");

    // Multiplication with width expansion: 8-bit * 8-bit -> 16-bit
    auto prod = a * b;
    static_assert(decltype(prod)::width == 16, "Prod width should be 16");
    TEST_ASSERT_EQ(prod.to_int(), 1500, "8-bit * 8-bit product");

    // Signed multiplication
    ac_int<8, true> neg_b = -30;
    auto neg_prod = a * neg_b;
    TEST_ASSERT_EQ(neg_prod.to_int(), -1500, "Signed multiplication with negative operand");

    // Division and modulo
    ac_int<10, true> dividend = 105;
    ac_int<6, true> divisor = 10;
    auto div_res = dividend / divisor;
    auto mod_res = dividend % divisor;
    TEST_ASSERT_EQ(div_res.to_int(), 10, "Division 105 / 10");
    TEST_ASSERT_EQ(mod_res.to_int(), 5, "Modulo 105 % 10");

    // Unary minus
    auto unary_neg = -a;
    TEST_ASSERT_EQ(unary_neg.to_int(), -50, "Unary minus -a");

    // Compound assignments
    ac_int<12, true> acc = 100;
    acc += a;
    TEST_ASSERT_EQ(acc.to_int(), 150, "Compound +=");
    acc -= b;
    TEST_ASSERT_EQ(acc.to_int(), 120, "Compound -=");
    acc *= 2;
    TEST_ASSERT_EQ(acc.to_int(), 240, "Compound *=");

    // Increment / Decrement
    ac_int<8, true> inc = 10;
    TEST_ASSERT_EQ((++inc).to_int(), 11, "Prefix increment");
    TEST_ASSERT_EQ((inc++).to_int(), 11, "Postfix increment return value");
    TEST_ASSERT_EQ(inc.to_int(), 12, "Postfix increment new value");
    TEST_ASSERT_EQ((--inc).to_int(), 11, "Prefix decrement");
    TEST_ASSERT_EQ((inc--).to_int(), 11, "Postfix decrement return value");
    TEST_ASSERT_EQ(inc.to_int(), 10, "Postfix decrement new value");
}

void test_ac_int_bitwise_and_slicing() {
    std::cout << "--- Running: test_ac_int_bitwise_and_slicing ---" << std::endl;

    ac_int<8, false> x = 0xAA; // 10101010
    ac_int<8, false> y = 0x0F; // 00001111

    // Bitwise AND, OR, XOR
    auto and_res = x & y;
    TEST_ASSERT_EQ(and_res.to_int(), 0x0A, "Bitwise AND");

    auto or_res = x | y;
    TEST_ASSERT_EQ(or_res.to_int(), 0xAF, "Bitwise OR");

    auto xor_res = x ^ y;
    TEST_ASSERT_EQ(xor_res.to_int(), 0xA5, "Bitwise XOR");

    auto not_res = ~x;
    TEST_ASSERT_EQ(not_res.to_uint(), 0x55, "Bitwise NOT (masked to 8 bits)");

    // Shifts
    auto shl = y << 2;
    TEST_ASSERT_EQ(shl.to_int(), (0x0F << 2) & 0xFF, "Shift left << 2");

    auto shr = x >> 2;
    TEST_ASSERT_EQ(shr.to_int(), 0xAA >> 2, "Shift right >> 2");

    // Bit indexing operator[]
    TEST_ASSERT_EQ(x[0], 0, "Bit 0 of 0xAA is 0");
    TEST_ASSERT_EQ(x[1], 1, "Bit 1 of 0xAA is 1");
    TEST_ASSERT_EQ(x[7], 1, "Bit 7 of 0xAA is 1");

    // Slicing: slc<Width>(offset)
    ac_int<16, false> word = 0xABCD;
    auto lo_byte = word.slc<8>(0);
    static_assert(decltype(lo_byte)::width == 8, "Slice width must be 8");
    TEST_ASSERT_EQ(lo_byte.to_int(), 0xCD, "Lower 8-bit slice");

    auto hi_byte = word.slc<8>(8);
    TEST_ASSERT_EQ(hi_byte.to_int(), 0xAB, "Upper 8-bit slice");

    auto mid_nibble = word.slc<4>(4);
    TEST_ASSERT_EQ(mid_nibble.to_int(), 0xC, "Middle 4-bit slice [7:4]");

    // set_slc: modify subrange
    word.set_slc(4, ac_int<4, false>(0x5)); // replace 'C' with '5' -> 0xAB5D
    TEST_ASSERT_EQ(word.to_int(), 0xAB5D, "set_slc(4, 0x5)");
}

void test_ac_int_comparisons() {
    std::cout << "--- Running: test_ac_int_comparisons ---" << std::endl;

    ac_int<10, true> a = 100;
    ac_int<10, true> b = 200;
    ac_int<10, true> c = 100;
    ac_int<10, true> neg = -50;

    TEST_ASSERT(a == c, "a == c");
    TEST_ASSERT(a != b, "a != b");
    TEST_ASSERT(a < b, "a < b");
    TEST_ASSERT(a <= c, "a <= c");
    TEST_ASSERT(b > a, "b > a");
    TEST_ASSERT(b >= a, "b >= a");
    TEST_ASSERT(neg < a, "neg < positive");
    TEST_ASSERT(a > neg, "positive > neg");
}

// =============================================================================
// 2. ac_fixed Test Cases
// =============================================================================

void test_ac_fixed_basics_and_scaling() {
    std::cout << "--- Running: test_ac_fixed_basics_and_scaling ---" << std::endl;

    // ac_fixed<10, 2, true>: W=10, I=2, F=8 (Q2.8)
    using fixed10_t = ac_fixed<10, 2, true>;
    static_assert(fixed10_t::kWordLength == 10, "Word length must be 10");
    static_assert(fixed10_t::kIntLength == 2, "Int length must be 2");
    static_assert(fixed10_t::kFractionBits == 8, "Fraction bits must be 8");

    // Integer 1 initialized to Q2.8 -> raw value = 1 << 8 = 256
    fixed10_t one(1);
    TEST_ASSERT_EQ(one.raw, 256, "Integer 1 in Q2.8 has raw = 256");

    // from_raw helper
    fixed10_t half = fixed10_t::from_raw(128); // 128 / 256 = 0.5
    TEST_ASSERT_EQ(half.raw, 128, "0.5 in Q2.8 has raw = 128");

    fixed10_t quarter = fixed10_t::from_raw(64); // 64 / 256 = 0.25
    TEST_ASSERT_EQ(quarter.raw, 64, "0.25 in Q2.8 has raw = 64");

    // Negative representation: -0.5 is -128 (sign-extended in 10 bits: 0x380)
    fixed10_t neg_half = fixed10_t::from_raw(-128);
    TEST_ASSERT_EQ(neg_half.raw, -128, "-0.5 in Q2.8 has raw = -128");

    // Cross-precision conversion:
    // Q2.8 (half, raw=128) converted to Q2.22 (ac_fixed<24, 2, true>):
    // Fraction bits expand from 8 to 22 (shift left by 14 bits):
    // 128 << 14 = 2097152 (0x200000)
    using fixed24_t = ac_fixed<24, 2, true>;
    fixed24_t half_q22(half);
    TEST_ASSERT_EQ(half_q22.raw, 2097152, "Converting Q2.8 (0.5) to Q2.22 shifts left to raw = 2097152");

    // Narrowing conversion:
    // Q2.22 (raw=2097152) converted back to Q2.8:
    // 2097152 >> 14 = 128
    fixed10_t half_back(half_q22);
    TEST_ASSERT_EQ(half_back.raw, 128, "Converting Q2.22 back to Q2.8 shifts right to raw = 128");
}

void test_ac_fixed_arithmetic() {
    std::cout << "--- Running: test_ac_fixed_arithmetic ---" << std::endl;

    using fixed10_t = ac_fixed<10, 2, true>; // Q2.8
    fixed10_t a = fixed10_t::from_raw(128);  // 0.5
    fixed10_t b = fixed10_t::from_raw(128);  // 0.5

    // Addition: 0.5 + 0.5 = 1.0
    // Result format is Q3.8 (raw: 128 + 128 = 256)
    auto sum = a + b;
    TEST_ASSERT_EQ(sum.raw, 256, "0.5 + 0.5 sum in raw format");

    // Target assignment to ac_fixed<11, 2, true> (Q2.9):
    // Q2.9 has F=9. Sum (Q3.8, F=8, raw=256) shifts left 1 bit -> raw = 512
    ac_fixed<11, 2, true> sum_q29 = a + b;
    TEST_ASSERT_EQ(sum_q29.raw, 512, "Sum converted to ac_fixed<11, 2, true> has raw = 512");

    // Multiplication: 1.0 (256) * 0.5 (128)
    fixed10_t one = fixed10_t::from_raw(256);
    auto prod1 = one * a; // 256 * 128 = 32768 in Q4.16
    // In Q4.16, 1.0 * 0.5 = 0.5 -> 0.5 * 2^16 = 32768
    TEST_ASSERT_EQ(prod1.raw, 32768, "1.0 * 0.5 product in Q4.16");

    // 0.5 * 0.5 = 0.25 -> 128 * 128 = 16384 in Q4.16 (0.25 * 2^16 = 16384)
    auto prod2 = a * b;
    TEST_ASSERT_EQ(prod2.raw, 16384, "0.5 * 0.5 product in Q4.16");

    // Compound addition & accumulator testing (matching MAC flow)
    using acc_t = ac_fixed<24, 2, true>; // Q2.22
    acc_t acc;
    TEST_ASSERT_EQ(acc.raw, 0, "Initial accumulator is 0");

    // Accumulate prod2 (0.25):
    // In Q2.22, 0.25 is 0.25 * 2^22 = 1048576
    acc += prod2;
    TEST_ASSERT_EQ(acc.raw, 1048576, "Accumulate 0.25 -> acc = 1048576");

    // Accumulate prod1 (0.5):
    // 0.5 * 2^22 = 2097152 -> new acc = 0.75 -> 3145728
    acc += prod1;
    TEST_ASSERT_EQ(acc.raw, 3145728, "Accumulate 0.5 -> acc = 3145728");
}

void test_ac_fixed_and_ac_int_interop() {
    std::cout << "--- Running: test_ac_fixed_and_ac_int_interop ---" << std::endl;

    // Convert ac_int to ac_fixed
    ac_int<8, true> int_val = 5;
    ac_fixed<12, 4, true> fixed_val = int_val.to_int();
    // In Q4.8, 5 is 5 << 8 = 1280
    TEST_ASSERT_EQ(fixed_val.raw, 1280, "Converting ac_int(5) to ac_fixed<12, 4>");

    // Extract raw bits using ac_int
    ac_int<12, true> extracted_raw = fixed_val.raw;
    TEST_ASSERT_EQ(extracted_raw.to_int(), 1280, "Extracted raw into ac_int");
}

// =============================================================================
// Main Runner
// =============================================================================

int main() {
    std::cout << "=================================================" << std::endl;
    std::cout << "  Starting Unit Tests for ac_int and ac_fixed    " << std::endl;
    std::cout << "=================================================" << std::endl;

    // 1. ac_int Tests
    test_ac_int_basics_and_sign_ext();
    test_ac_int_arithmetic();
    test_ac_int_bitwise_and_slicing();
    test_ac_int_comparisons();

    // 2. ac_fixed Tests
    test_ac_fixed_basics_and_scaling();
    test_ac_fixed_arithmetic();
    test_ac_fixed_and_ac_int_interop();

    std::cout << "=================================================" << std::endl;
    std::cout << "  Test Summary: " << g_pass_count << " / " << g_test_count << " assertions passed." << std::endl;
    if (g_fail_count > 0) {
        std::cerr << "  FAILED: " << g_fail_count << " assertions failed!" << std::endl;
        std::cout << "=================================================" << std::endl;
        return 1;
    }
    std::cout << "  ALL TESTS PASSED SUCCESSFULLY!" << std::endl;
    std::cout << "=================================================" << std::endl;
    return 0;
}

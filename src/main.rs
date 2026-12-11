// Correctness check on the target machine: r^2 <= n < (r + 1)^2.
fn check64(n: u64) {
    let r = n.isqrt();
    assert!(r as u128 * r as u128 <= n as u128 && (r as u128 + 1).pow(2) > n as u128, "u64 {n}: {r}");
}
fn check128(n: u128) {
    let r = n.isqrt();
    assert!(r.checked_mul(r).is_some_and(|s| s <= n) && (r + 1).checked_mul(r + 1).is_none_or(|s| s > n), "u128 {n}: {r}");
}
fn main() {
    let mut s = 0x9E37_79B9_7F4A_7C15u64;
    let mut next = || { s ^= s << 13; s ^= s >> 7; s ^= s << 17; s };
    for _ in 0..20_000_000u32 {
        let (a, b, k) = (next(), next(), next());
        let x = (a as u128) << 64 | b as u128;
        check64(a >> (k % 64));
        check128(x >> (k % 128));
        let (r32, r64) = ((a >> 32).max(1), b.max(1) as u128);
        for d in [0, 1] { check64(r32 * r32 - d); check128(r64 * r64 - d as u128); }
    }
    for (n64, n128) in [(0, 0), (1, 1), (u64::MAX, u128::MAX), (u32::MAX as u64, u64::MAX as u128), (1 << 32, 1 << 64), (1 << 62, 1 << 126)] {
        check64(n64); check128(n128);
    }
    println!("correctness check passed");
}

use std::env;
use std::time::Instant;

fn lcs(first: &str, second: &str) -> (usize, String) {
    // Работаем с символами, а не с отдельными байтами UTF-8.
    let a: Vec<char> = first.chars().collect();
    let b: Vec<char> = second.chars().collect();
    let n = a.len();
    let m = b.len();
    let mut dp = vec![vec![0; m + 1]; n + 1];

    // dp[i][j] — длина LCS первых i и j символов строк.
    for i in 1..=n {
        for j in 1..=m {
            if a[i - 1] == b[j - 1] {
                dp[i][j] = dp[i - 1][j - 1] + 1;
            } else {
                dp[i][j] = dp[i - 1][j].max(dp[i][j - 1]);
            }
        }
    }

    // Восстанавливаем один из ответов от конца строк к началу.
    let mut result = Vec::new();
    let mut i = n;
    let mut j = m;
    while i > 0 && j > 0 {
        if a[i - 1] == b[j - 1] {
            result.push(a[i - 1]);
            i -= 1;
            j -= 1;
        } else if dp[i - 1][j] >= dp[i][j - 1] {
            i -= 1;
        } else {
            j -= 1;
        }
    }
    result.reverse();
    (dp[n][m], result.into_iter().collect())
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let (first, second) = match args.as_slice() {
        [] => ("ABCBDAB", "BDCABA"),
        [first, second] => (first.as_str(), second.as_str()),
        _ => {
            eprintln!("Usage: main.exe [<first string> <second string>]");
            std::process::exit(1);
        }
    };

    let start = Instant::now();
    let (length, sequence) = lcs(first, second);
    let elapsed = start.elapsed();

    println!("First: {first:?}");
    println!("Second: {second:?}");
    println!("LCS length: {length}");
    println!("LCS: {sequence:?}");
    println!("Time: {:.3} ms", elapsed.as_secs_f64() * 1000.0);
}

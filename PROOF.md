# The Mathematics of Tarot-Ching

Tarot-Ching derives a three-card Tarot de Marseille spread from an I Ching coin cast: the left card from the cast, the middle card drawn, the right card derived from both. This document proves that each card is exactly as likely as any other it could be, and that the I Ching cast keeps its traditional odds. Every claim here is also checked by a test that enumerates every case with exact rational arithmetic (§6).

---

## Overview

### The reading as a random experiment

1. **The cast.** Eighteen fair coins, three per line, line 1 (the bottom) first. A line's value is $6$ plus its number of heads: $6$ (old yin) and $9$ (old yang) are moving lines, $7$ and $8$ are not. This is the standard three-coin method. Read in order as binary digits (heads $= 1$, the first coin most significant), the coins give an integer $H$, uniform on $\{0, 1, \dots, 2^{18} - 1\}$.
2. **The left card.** $H$ gives a Major Arcanum $L \in \mathbb{Z}_{22}$ and a hidden trit $t \in \mathbb{Z}_3$ (§1). In about one cast in $4{,}520$, three more coins are needed (§2).
3. **The middle card.** $M$ is drawn uniformly from the $77$ cards other than $L$.
4. **The right card.** $R = (L + \Delta) \bmod 22$, a Major Arcanum, where the offset $\Delta \in \{1, \dots, 21\}$ is a function of $M$, $L$ and $t$ (§3).

The Majors are indexed by their Marseille numbers ($0$ Le Mat to $21$ Le Monde); a Minor by $14 \times \text{suit} + \text{rank}$, in $\{0, \dots, 55\}$.

### What is proved

For fair coins and a uniform draw, all exactly:

* **The hexagram keeps the three-coin odds:** the cast is never thrown away (Theorem 3).
* **$(L, t)$ is uniform on $\mathbb{Z}_{22} \times \mathbb{Z}_3$**, so $P(L = \ell) = 1/22$ and $t$ is independent of $L$ (Theorems 2 and 3).
* **No Major appears twice:** $R \neq L$, and $R \neq M$ (Proof 3.1).
* **$P(R = r \mid L) = 1/21$** for each of the $21$ Majors other than $L$ (Proof 3.4), so **$P(R = r) = 1/22$** (Proof 3.5).
* **Given $L$ and $M$, $R$ is one of exactly three Majors, each with probability $1/3$** (Proof 3.6).

### Three obstacles, three devices

* **$22$ does not divide $2^n$.** No function of any fixed number of coins is uniform over the $22$ Majors (Theorem 1). The cast's $262{,}144$ states are cut to the largest multiple of $66 = 22 \times 3$, which gives $L$ and $t$ together (Theorem 2). The $58$ states left over are not recast, which would bias the hexagram: they are extended by **steering tosses** of three more coins, recycling the leftover until it falls in a whole block of $66$ (Theorem 3).
* **$21$ does not divide $77$.** Given $L$, the draw has $77 = 7 \times 11$ equally likely outcomes, so no function of $L$ and $M$ alone can make $R$ exactly $1/21$ given $L$ (Proposition 3.3). The hidden trit, taken from the cast, enlarges the space to $3 \times 77 = 231 = 11 \times 21$.
* **$R$ must avoid $L$ and $M$.** The offset is never $0$, so $R \neq L$. When $M$ is a Major, the offset is an affine bijection of $\mathbb{Z}_{21}$ with no fixed point, since the equation for one has no solution modulo $3$ (Proofs 3.1, 3.2). When $M$ is a Minor, three shifted copies of $56 = 2 \times 21 + 14$ have surplus blocks of $14$ that cover $\mathbb{Z}_{21}$ exactly twice (Proof 3.4).

Apart from a simulated cast or draw, the only randomness that is not the user's own is the steering tosses: on average $2.24 \times 10^{-4}$ tosses per cast. Everything else is a deterministic function of the user's coins and the user's card.

---

## 1. The Left Card: Exact $1/22$ from the Coin Cast

Let $\Omega$ be the sample space of a standard I Ching cast. Under every standard model, $|\Omega|$ is a power of $2$:

* Static Yin/Yang hexagrams: $|\Omega| = 2^6 = 64$
* Combinatorial line-value sequences ($6, 7, 8, 9$): $|\Omega| = 4^6 = 2^{12} = 4{,}096$
* Three-coin divination microstates: $|\Omega| = 8^6 = 2^{18} = 262{,}144$
* Yarrow-stalk divination microstates: $|\Omega| = 16^6 = 2^{24} = 16{,}777{,}216$

**Theorem 1 (No Single-Pass Deterministic Uniformity).** *There is no deterministic function $f: \Omega \to \mathbb{Z}_{22}$ that maps a uniformly distributed power-of-2 sample space $\Omega$ (with $|\Omega| = 2^n$) to a strictly uniform distribution over the $22$ Major Arcana.*

**Proof.** Suppose such a function $f$ existed. Then each preimage $f^{-1}(c)$ for $c \in \mathbb{Z}_{22}$ would have the same cardinality $k = |f^{-1}(c)|$, implying:

$$2^n = |\Omega| = \sum_{c=0}^{21} |f^{-1}(c)| = 22k$$

Since $22 = 2 \times 11$, this requires $11 \mid 2^n$. However, $\gcd(2^n, 11) = 1$ for all $n \ge 0$, a contradiction. $\blacksquare$

**Corollary 1.1 (No Bounded Exact Procedure).** *Any procedure that makes $L$ exactly uniform from fair coins must, for some outcomes, use arbitrarily many tosses.* If it never used more than $n$ tosses, every event it decides would have probability $k / 2^n$ for an integer $k$, and $1/22$ is not of that form. So the unbounded (though rapidly vanishing) tail of Theorem 3 is not a flaw of the construction: every exact method has one.

### The 66-Cell Reduction

Representing the $18$ ordered coin tosses (Heads $= 1$, Tails $= 0$, the first coin of line 1 most significant) as an integer $H \in \{0, 1, \dots, 2^{18} - 1\}$ yields $262{,}144$ equiprobable microstates. The left card needs $22$ equal parts and the right card needs an independent trit (§3), so the reduction is to $66 = 22 \times 3$ cells:

$$262{,}144 = 66 \times 3{,}971 + 58$$

**Lemma 2.1 (The 66-Cell Map).** *For every integer $v \ge 0$, the pair $\left(v \bmod 22,\ \lfloor v / 22 \rfloor \bmod 3\right)$ depends only on $v \bmod 66$, and as a function of $v \bmod 66$ it is a bijection $\mathbb{Z}_{66} \to \mathbb{Z}_{22} \times \mathbb{Z}_3$.*

**Proof.** Write $v = 66a + b$ with $0 \le b < 66$. Then $v \bmod 22 = b \bmod 22$ and $\lfloor v/22 \rfloor = 3a + \lfloor b/22 \rfloor$, so $\lfloor v/22 \rfloor \bmod 3 = \lfloor b/22 \rfloor$. The map $b \mapsto (b \bmod 22, \lfloor b/22 \rfloor)$ gives the two digits of $b$ in mixed radix $(3, 22)$, a bijection from $\{0, \dots, 65\}$ onto $\mathbb{Z}_{22} \times \mathbb{Z}_3$. $\blacksquare$

**Theorem 2 (Exact Uniformity on the Accepted Casts).** *Conditional on $H < 262{,}086 = 66 \times 3{,}971$, the pair*
$$L = H \bmod 22 \in \mathbb{Z}_{22}, \qquad t = \left\lfloor \frac{H}{22} \right\rfloor \bmod 3 \in \mathbb{Z}_3$$
*is strictly uniform over $\mathbb{Z}_{22} \times \mathbb{Z}_3$. Therefore, $L$ and $t$ are statistically independent with $P(L = \ell) = 1/22$ and $P(t = \tau) = 1/3$.*

**Proof.** $H$ is uniform on $\{0, \dots, 262{,}085\}$, a set in which each residue modulo $66$ occurs exactly $3{,}971$ times. By Lemma 2.1, each $(\ell, \tau)$ is the image of exactly one residue, hence of exactly $3{,}971$ casts. $\blacksquare$

The remaining $58$ states, $H \ge 262{,}086$, occur with probability $58 / 262{,}144 \approx 1 / 4{,}520$. §2 settles them.

---

## 2. Steering Tosses: The Leftover Recycled, the Hexagram Kept

### Why the leftover is not recast

The obvious remedy, rejection sampling, recasts all $18$ coins whenever $H \ge 262{,}086$. That keeps $(L, t)$ uniform but distorts the hexagram. Since $262{,}086 = 2^{18} - 64 + 6$, the $58$ rejected states are exactly those whose first $12$ coins are all heads and whose last $6$ read at least $6$: every one of them has **lines 1 to 4 all old yang** (value $9$). Under the coin method that pattern has probability $(1/8)^4 = 64 / 2^{18}$; conditioned on acceptance it keeps only $6$ of its $64$ casts, and becomes
$$\frac{6}{262{,}086} \quad \text{instead of} \quad \frac{64}{262{,}144},$$
about $10.7$ times too rare. A system that claims the traditional cast cannot do that, so the cast is kept and only the derivation of $(L, t)$ is extended.

### The procedure

Keep a value $v$ and a size $s$, starting from $(v, s) = (H, 2^{18})$, and repeat:

1. Let $w = s - (s \bmod 66)$, the largest multiple of $66$ not above $s$.
2. If $v < w$, stop, with
   $$L = v \bmod 22, \qquad t = \left\lfloor \frac{v}{22} \right\rfloor \bmod 3.$$
3. Otherwise toss three coins, read the same way as the cast as $c \in \{0, \dots, 7\}$, and set
   $$(v, s) \leftarrow \big(8(v - w) + c,\ 8(s - w)\big).$$

For almost every cast the procedure stops at once and is Theorem 2. For a leftover cast, the first steering toss gives $H_2 = 8(H - 262{,}086) + c$ over $58 \times 8 = 464 = 66 \times 7 + 2$ states: $462$ of them resolve, and $2$ carry into another toss the same way. This is the idea of recycling the rejected remainder instead of discarding it, as in Lumbroso's Fast Dice Roller (2013); here each step adds three coins, the gesture of casting a line, and the target is a whole block of $66$.

The steering tosses are always made by the calculator, even when the cast was made by hand: they belong to the derivation, not to the cast.

**Theorem 3 (Steering Is Exact).** *For fair coins:*

1. *the procedure stops with probability $1$;*
2. *$(L, t)$ is exactly uniform over $\mathbb{Z}_{22} \times \mathbb{Z}_3$, and independent of the number of steering tosses used;*
3. *the hexagram, its moving lines and its outcome hexagram have exactly the three-coin method's distribution.*

**Proof.** The sizes do not depend on the outcomes: $s_0 = 2^{18}$ and $s_{k+1} = 8\,(s_k \bmod 66)$.

*Invariant.* Conditional on the procedure reaching step $k$, $v_k$ is uniform on $\{0, \dots, s_k - 1\}$. This holds at $k = 0$. If it holds at step $k$ and the procedure continues ($v_k \ge w_k$), then $v_k - w_k$ is uniform on $\{0, \dots, s_k - w_k - 1\}$, and $c$ is uniform on $\{0, \dots, 7\}$ and independent of it, so $8(v_k - w_k) + c$ is uniform on $\{0, \dots, 8(s_k - w_k) - 1\} = \{0, \dots, s_{k+1} - 1\}$.

*Part 2.* Conditional on stopping at step $k$, $v_k$ is uniform on $\{0, \dots, w_k - 1\}$, and $66 \mid w_k$, so $v_k \bmod 66$ is uniform on $\mathbb{Z}_{66}$ and, by Lemma 2.1, $(L, t)$ is uniform on $\mathbb{Z}_{22} \times \mathbb{Z}_3$. This holds for every $k$, so it holds for the mixture over $k$, and $(L, t)$ is independent of $k$.

*Part 1.* For $k \ge 1$, $s_k = 8r$ with $r = s_{k-1} \bmod 66 \in \{1, \dots, 65\}$ (if $r = 0$ the procedure has already stopped), so $8 \le s_k \le 520$. A step with $s_k < 66$ resolves nothing, but multiplies the size by $8$, so among any three consecutive steps from $k = 1$ on, at least one has $s_k \ge 66$. Such a step stops with probability $w_k / s_k \ge 66 / 520 > 1/8$. Hence the probability of not having stopped after $3j + 1$ steps is at most $(7/8)^j \to 0$.

*Part 3.* The hexagram, its moving lines and its outcome are functions of the $18$ coins alone, and no cast is discarded or repeated; the steering coins enter only $(L, t)$. So the lines are independent, each $6$ or $9$ with probability $1/8$ and $7$ or $8$ with probability $3/8$, exactly as in the three-coin method. $\blacksquare$

**How often.** With $N$ the number of steering tosses:

| | probability | about |
|---|---|---|
| $N \ge 1$ | $58 / 2^{18}$ | $1$ in $4{,}520$ |
| $N \ge 2$ | $2 / (8 \cdot 2^{18}) = 2^{-20}$ | $1$ in $1.05$ million |
| $N \ge 3$ | $2^{-20}$ | the same: $2$ leftover states become $16$, too few for a block of $66$ |
| $N \ge 4$ | $2^{-20} \cdot 62 / 128$ | $1$ in $2.16$ million |

and $E[N] \approx 2.237 \times 10^{-4}$.

---

## 3. The Right Card: The Non-Repeating Three-Card Spread

In the three-card spread $(L, M, R)$:

* $L \in \mathbb{Z}_{22}$ is the Left Major Arcana card derived from the cast, with the hidden trit $t \in \mathbb{Z}_3$ (§1–2).
* $M$ is drawn uniformly at random from the remaining $77$ cards: $56$ Minor Arcana (indexed $m \in \{0, \dots, 55\}$) and $21$ Major Arcana ($M \in \mathbb{Z}_{22} \setminus \{L\}$). The draw is made after $L$ is known and without knowledge of $t$, so given $L$, $M$ is independent of $t$.
* $R \in \mathbb{Z}_{22}$ is computed via a cyclic offset $\Delta \in \{1, 2, \dots, 21\}$:
  $$R = (L + \Delta) \bmod 22$$

The offset $\Delta$ is defined piecewise:

$$\Delta(M, L, t) = \begin{cases} ((m + 7t) \bmod 21) + 1 & \text{if } M \text{ is Minor with index } m \in \{0, \dots, 55\} \\ ((4d - 3 + 3t) \bmod 21) + 1 & \text{if } M \text{ is Major, where } d = (M - L) \bmod 22 \in \{1, \dots, 21\} \end{cases}$$

### Proof 3.1: Zero Major Arcana Repeats ($R \neq L$ and $R \neq M$)

1. **$R \neq L$:** By construction, $\Delta \in \{1, 2, \dots, 21\}$, so $\Delta \not\equiv 0 \pmod{22}$, which immediately guarantees $R = (L + \Delta) \bmod 22 \neq L$.
2. **$R \neq M$ when $M$ is Major:** Since $M = (L + d) \bmod 22$ with $d \in \{1, \dots, 21\}$, a collision $R = M$ occurs if and only if $\Delta = d$. Since both $\Delta$ and $d$ lie in $\{1, \dots, 21\}$, $\Delta = d$ implies $\Delta \equiv d \pmod{21}$. Substituting the Major branch formula:
   $$\Delta \equiv (4d - 3 + 3t) + 1 \equiv 4d - 2 + 3t \pmod{21}$$
   Setting $\Delta \equiv d \pmod{21}$ yields:
   $$3d \equiv 2 - 3t \pmod{21}$$
   Reducing both sides modulo $3$ gives $0 \equiv 2 \pmod{3}$, a contradiction. Hence $\Delta \neq d$ for all $d \in \{1, \dots, 21\}$ and all $t \in \{0, 1, 2\}$, so $R \neq M$ always. $\blacksquare$

### Proof 3.2: Bijection on the Major Branch

For any fixed $t \in \{0, 1, 2\}$, consider the map $g_t(d) = (4d - 3 + 3t) \bmod 21$ on $\mathbb{Z}_{21}$. Because $\gcd(4, 21) = 1$, multiplication by $4$ is invertible in $\mathbb{Z}_{21}$ ($4^{-1} \equiv 16 \pmod{21}$), so $g_t$ is a **bijection** on $\mathbb{Z}_{21}$. Adding $1$ maps $\{0, \dots, 20\}$ bijectively onto $\{1, \dots, 21\}$. Therefore, for each fixed $t$, the $21$ remaining Major Arcana produce each offset $\Delta \in \{1, \dots, 21\}$ **exactly once**. $\blacksquare$

### Proposition 3.3: The Trit Is Necessary

Without the trit (taking $t = 0$ always), the conditional sample space given $L$ has size $77$. Because $77 = 7 \times 11$ is not divisible by $3$, $21 \nmid 77$, so no deterministic function of $(L, M)$ alone can achieve exact $1/21$ conditional uniformity. The flattest possible distribution over $21$ outcomes from $77$ equiprobable states is given by the Euclidean division $77 = 3 \times 21 + 14$: fourteen outcomes with count $4$ ($4/77 \approx 5.195\%$) and seven outcomes with count $3$ ($3/77 \approx 3.896\%$).

The formula with $t = 0$ attains that optimum:

* The $56$ Minor Arcana satisfy $56 = 2 \times 21 + 14$, contributing $3$ counts to $\Delta \in \{1, \dots, 14\}$ and $2$ counts to $\Delta \in \{15, \dots, 21\}$.
* The $21$ Major Arcana contribute $1$ count to every $\Delta \in \{1, \dots, 21\}$ (by Proof 3.2).
* Summing both branches yields $3 + 1 = 4$ counts for $\Delta \in \{1, \dots, 14\}$ and $2 + 1 = 3$ counts for $\Delta \in \{15, \dots, 21\}$. $\blacksquare$

So the best a two-card derivation can do is $9\%$ too likely for fourteen right cards and $18\%$ too unlikely for seven, relative to $1/21$; the trit removes the error entirely.

### Proof 3.4: Exact $1/21$ Conditional Uniformity

By Theorem 3, $t \sim \text{Uniform}\{0, 1, 2\}$ independent of $L$, and given $L$ the draw $M$ is independent of $t$. So the conditional sample space $(t, M)$ given $L$ has $3 \times 77 = 231 = 11 \times 21$ equiprobable states.

1. **Minor branch ($3 \times 56 = 168$ states):** For each $t \in \{0, 1, 2\}$, $m \in \{0, \dots, 55\}$ covers all of $\mathbb{Z}_{21}$ twice, plus a contiguous surplus block of length $14$:
   * $t = 0$: surplus on $\{0, \dots, 13\} \pmod{21}$
   * $t = 1$: surplus on $\{7, \dots, 20\} \pmod{21}$
   * $t = 2$: surplus on $\{14, \dots, 20\} \cup \{0, \dots, 6\} \pmod{21}$

   Partitioning $\mathbb{Z}_{21}$ into three disjoint blocks of $7$ ($\{0..6\}, \{7..13\}, \{14..20\}$), each block appears in **exactly two** of the three surplus sets. Including the $2$ baseline covers per $t$, every offset $\Delta \in \{1, \dots, 21\}$ occurs:
   $$3 \times 2 + 2 = 8 \text{ times out of } 168$$

2. **Major branch ($3 \times 21 = 63$ states):** By Proof 3.2, every offset $\Delta \in \{1, \dots, 21\}$ occurs once for each $t \in \{0, 1, 2\}$, for a total of **$3$ times out of $63$**.

3. **Combined conditional distribution:** Summing both disjoint branches, every offset $\Delta \in \{1, \dots, 21\}$, and thus every remaining Major Arcana $r \in \mathbb{Z}_{22} \setminus \{L\}$, occurs $8 + 3 = 11$ times out of $231$:
   $$P(R = r \mid L) = \frac{11}{231} = \frac{1}{21} \quad \text{for all } r \neq L$$
   $\blacksquare$

### Proof 3.5: Exact $1/22$ Unconditional Uniformity of $R$

By Proof 3.4 the distribution of $\Delta$ does not depend on $L$: it is uniform on $\{1, \dots, 21\}$. Since $L \sim \text{Uniform}(\mathbb{Z}_{22})$, for any $r \in \mathbb{Z}_{22}$:

$$P(R = r) = \sum_{\delta=1}^{21} P(\Delta = \delta) \, P(L = (r - \delta) \bmod 22) = \sum_{\delta=1}^{21} P(\Delta = \delta) \cdot \frac{1}{22} = \frac{1}{22}$$

Thus the Right card $R$ is unconditionally uniform across all $22$ Major Arcana. $\blacksquare$

### Proof 3.6: Three Right Cards for Each Left and Middle

Fix $L$ and $M$. The three values of $t$ give three distinct offsets: on the Minor branch, $\Delta - 1 \equiv m + 7t \pmod{21}$, and $7$ and $14$ are not $0$ modulo $21$; on the Major branch, $\Delta - 1 \equiv 4d - 3 + 3t \pmod{21}$, and $3$ and $6$ are not $0$ modulo $21$. So $R$ takes three distinct values, none of them $L$ or $M$ (Proof 3.1). Since $t$ is uniform and independent of $(L, M)$:
$$P(R = r \mid L, M) = \frac{1}{3} \quad \text{for each of the three}.$$
$\blacksquare$

---

## 4. What Is Exact, and What Is Not

The claims above are exact over the random experiment: the coins, any steering tosses, and the draw. They are not claims about what the reader sees.

* **Once the left and middle cards are seen, the right card is one of three** (Proof 3.6), and the cast picks which. Given the cast itself, $t$ is fixed (unless the cast needed steering), so $R$ is a function of the cast and $M$. This is the design: the hexagram chooses among three, and the triplets $\{R_0, R_1, R_2\}$ belonging to each $(L, M)$ form clusters of their own.
* **The left card is not uniform given the hexagram, and cannot be.** Each primary hexagram arises from exactly $4^6 = 4{,}096 = 22 \times 186 + 4$ casts (each line has $4$ coin patterns of each polarity). For a hexagram whose lines 1 to 4 are not all yang, $P(L = \ell \mid \text{hexagram})$ is a multiple of $1/4{,}096$, never $1/22$. The coin order matters: casts with the same line values but different coins may give different left cards.
* **Fair coins.** The exactness holds for fair coins, as in a simulated cast. Real coins are slightly biased toward the side they start on: about $51\%$ (Diaconis, Holmes and Montgomery, 2007), and about $50.8\%$ over some $350{,}000$ recorded flips (Bartoš et al., 2023). A cast by hand is uniform very nearly, not exactly.
* **A uniform draw.** A physical deck is uniform only if well shuffled: about seven riffle shuffles for $52$ cards (Bayer and Diaconis, 1992). A simulated draw takes the platform's secure random source.

---

## 5. A Limit: Why There Is No Fourth Card

An earlier design added a fourth card from the outcome hexagram when lines moved. It was dropped, and the reason is a negative result worth stating.

Once $L$, $M$ and $R$ are seen, the only chance left to choose a fourth card is the rest of the cast: the casts that give the same $(L, t)$. The outcome hexagram adds none, since flipping the moving lines maps those casts onto each other. The fourth card's pool is $19$ or $20$ cards, and those cast counts are rarely a multiple of either. Counting exactly over every cast, an exactly even fourth card would need calculator tosses in at least $1$ reading in $440$ if it need only be even given $L$, $M$ and $R$; $1$ in $48$ if also given which cards are in motion; $1$ in $13$ if also given each card's motion; $1$ in $7$ if also given which lines move; and in every reading if given the hexagrams themselves. Each further thing a card must be even given costs chance the cast does not have, until the calculator, not the cast, is choosing the card. The steering tosses of §2, at $1$ cast in $4{,}520$, are the most the system accepts.

The counts are made by `engine/lab/entropy.py`.

---

## 6. Verification by Enumeration

Every claim above is also a test that enumerates every case and counts with exact integers or rationals (`fractions.Fraction`), never floating point and never by sampling. They run in the reference engine (Python, standard library only), and again against the app's own port of the engine (Dart), which must besides reproduce the engine's expected outputs for every input in `vectors/`.

| Claim | Test | Cases |
|---|---|---|
| Theorem 2, and the $58$ leftover casts all have lines 1 to 4 old yang | `engine/tests/test_left.py` | all $262{,}144$ values of $H$ |
| Theorem 3: $(L, t)$ exactly uniform with steering, and the tail probabilities | `engine/tests/test_left.py` | every leftover cast with every steering sequence up to $4$ tosses ($58 \times 8^4$ paths), as exact masses |
| Proofs 3.1, 3.2, 3.4 to 3.6 and Proposition 3.3 | `engine/tests/test_right.py` | all $22 \times 3 \times 77 = 5{,}082$ triples $(L, t, M)$ |
| A still spread (no moving line) has probability $(3/4)^6$ | `engine/tests/test_motion.py` | all $4^6$ line-value sequences, weighted |
| The port | `app/test/engine/proofs_test.dart` | the same enumerations in Dart |

---

## References

* P. Diaconis, S. Holmes and R. Montgomery, "Dynamical Bias in the Coin Toss", *SIAM Review* 49(2), 2007.
* F. Bartoš et al., "Fair Coins Tend to Land on the Same Side They Started: Evidence from 350,757 Flips", 2023.
* D. Bayer and P. Diaconis, "Trailing the Dovetail Shuffle to Its Lair", *Annals of Applied Probability* 2(2), 1992.
* J. Lumbroso, "Optimal Discrete Uniform Generation from Coin Flips, and Applications", 2013.
* A. Jodorowsky and M. Costa, *The Way of Tarot*, 2009: the three-card reading.

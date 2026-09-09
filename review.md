# Review points

## Page 1

>Abstract—
>Earlier studies fused the map() and filter() operations
>of Java Stream pipelines, at the bytecode level, into a single
>mapMulti()

- Why is there a new line after "Abstract—"?
- Which earlier studies? We need a citation link.
- What does "fused" mean here?

> steady-state execution time

- What is that?

> Index Terms—Java, Object-Oriented Programming, Stream
>Fusion

- It's not about OOP.

> However, it relies heavily on
> virtual calls to temporary objects.

- What are "temporary" objects?

> Finally, an optimization at this
> level applies to artifacts as they ship: no source code is needed,
> no dependency is recompiled, and the compiler that produced
> them stays as it is, while the φ-calculus expressions we rewrite
> transcribe bytecode instead of abstracting it, so nothing has to
> be reconstructed on the way back down.

- "Filler" — too wordy, not adding substance.

> We call a stream operation sink-free if it interacts with
> the pipeline only by receiving and emitting items, never
> controlling the traversal of the stream. In our study, we asked
> the following research questions:

- We need a precise list instead of just an explanation, or at least some examples — there aren't that many of them.

## Page 2

> Φ.distill, a normal form for sink-free per-item op-
> erations: mapping, filtering, peeking, and the stateful
> operations all become pragmas of one shape, whose
> per-item state the fused lambda captures as a single list,
> so that fusion is one binary merge rule instead of one
> rule per pair of operation kinds.

- Nobody knows about "pragmas" — the term wasn't mentioned anywhere before this. It's introduced only in passing on page 1 ("lifts opcodes to so-called pragmas using rewriting rules") and never formally defined.

> Φ.distill

- How might it be a contribution? It's just a technical detail, not the outcome.

> Two licenses that bytecode grants and Java source does
> not: mapping operations with unrelated element types
> merge into one body, because the verifier retypes a local
> slot at every store; and where a primitive meets a wrapper,
> a boxing operation is synthesized instead of the merge
> being abandoned.

- Incomprehensible without more context.

> All non-static methods of the Stream interface in the
> java.util.stream package are either non-terminal or
> terminal. Non-terminal methods, like limit() or peek(),
> return instances of the Stream interface, thus letting the
> pipeline continue, while terminal methods, like count() or
> sum(), return something else, turning a pipeline into a result.

- Weak definition.

AI spots:
  1. sum() isn't a method of Stream<T>. It's declared on IntStream, LongStream, and DoubleStream, not on the generic
     Stream interface. If you're describing "methods of the Stream interface," pairing count() (which is on Stream<T>)
     with sum() (which isn't) is inconsistent — better to pick two examples that both live on Stream<T>, e.g. count()
     and collect(), or explicitly broaden the claim to "the Stream API" rather than "the Stream interface."
  2. "return instances of the Stream interface" is too narrow for non-terminal methods. Operations like mapToInt(),
     mapToObj(), boxed() return IntStream/LongStream/DoubleStream, which implement BaseStream, not Stream<T> itself. So
     the accurate umbrella term is BaseStream, not Stream.
  3. Minor completeness gap: some terminal operations return void (e.g. forEach(), close()), which fits "turning a
     pipeline into a result" only loosely — a side effect isn't really "a result" in the return-value sense. Might be
     worth a caveat or just picking examples with actual return values (count(), collect(), reduce()).

## Page 3

> We created 12 benchmarks and published them in an open
> GitHub repository7. Each benchmark consists of a few stream
> pipelines, all exercising one facet of the API: stateless and
> stateful intermediate operations, gatherers, composed collec-
> tors, reductions, fan-outs, materializing terminals, concurrent
> execution, per-pipeline overhead, stream sources, text streams,
> and short-circuiting terminals.

- It would be nice to know how many individual stream pipelines we are testing — 12, 100, 1000, 1000000?

> Third, verifiability: each benchmark folds
> the results of its pipelines into a single long and compares
> it with a precomputed constant, so a rewrite that changes
> the behavior of a pipeline aborts the measurement instead of
> silently scoring wrong code. 

- It's a weak check. What about checking side effects?
- Moreover, we can compute 100L as 33L+77L or 50L+50L and accidentally get the same number.

> so the JIT compiler cannot discard the work being measured.

- What do you mean?

> Besides, some pipelines
> chain enough distinct lambdas to turn the call sites inside the
> stream library megamorphic, reproducing the profile pollution
> that gives fusion its opportunity.

- "Megamorphic"? What is that?


## Page 4

>IADD:
> pattern
>B1, φ ↦→Φ.imul, B2 −→
>replacement
>B1, φ ↦→Φ.iadd, B2.

- The example is too strange. Why do we replace imul with iadd? It's strange.

## Page 5

> C. Lifting Pragmas to Φ.distill
> D. Two Φ.distill Pragmas to a Single Φ.distill
> E. Φ.distill Pragmas to Φ.mapMulti Pragmas

- All of these steps are just parts of the algorithm, and all of them look like an
ad-hoc solution without any proof that they won't break an existing program.
Where is the formal verification?

## Page 6

> To answer RQ1, we ran the benchmarks of Section III
> on three JVMs

- Benchmarking alone can't answer this question.
- Moreover, there is a genuine mistrust of the benchmark — you might have created a benchmark just to meet your numbers
(in other words, the benchmark is constructed in a way that proves your findings and hides downsides).

> Four benchmarks are dominated by chains of fusible
> per-item operations: stateless, fold, sources, and
> overhead. 

- Nobody knows what "stateless," "fold," "sources," and "overhead" mean here — needs a definition or pointer to where they're introduced. (They appear to be benchmark names from Section III's list on page 3, but that's not obvious without cross-referencing.)


## Page 7


- TABLE 1 doesn't explain the numbers properly (magic numbers) — it just says:

> "Warm" and "Cold" are the execution time after fusion over the time
> before it, in the two regimes of Section V,

- Confirmed: the caption's phrasing ("execution time ... over the time before it") does describe a ratio, but calling it "the execution time" is imprecise — it should say "the ratio of execution times" or similar.

> Every operation the
> rewrite removes takes two interface dispatches out of the path
> of every item—the hop into that stage’s own Sink and the call
> from there into its lambda—and leaves in their place a static
> call into a concatenated method body, which the compiler
> inlines for free. The benchmarks whose count the rewrite
> leaves untouched show no consistent gain in either regime,
> since nothing left their per-item path.

- What does this mean?

> The mechanism is not allocation.
> With the JMH gc profiler
> on, stateless allocates 64.9 MB per operation before fu-
> sion and 64.9 MB after it, a change of +0.0%. The objects the
> rewrite deletes, one stage and one sink per removed operation,
> are allocated once per pipeline construction, while the profiler
> reports the bytes of a whole benchmark operation, in which
> a million items are traversed, so their absence cannot show
> against the per-item traffic. Among the benchmarks the rewrite
> fuses, the largest change is sources on Temurin (+1%), and
> the largest increase anywhere in the suite is materialize
> on Temurin (+122%).

- What does this mean?

## Page 8

> The rewrite is not free at build
> time, and the table prices it: T1 spent between 10 and 40
> seconds per repository, which is 43% to 88%

- This may be misleading: the measurements don't seem to include Docker's download/install time for
the required components, which could add up to a 10x slowdown to the build time.


> A passing test suite is evidence about the code its authors
> wrote, so we also tested the rewrite against code nobody wrote.

- This phrasing reads oddly.

> The programs reached 38 of the 38 operations the grammar
> spans

- What does this mean?

> so we disassembled the bytecode of 500

- Disassembling is mentioned here for the first time without explanation.

The entire Section V just states observations without meaningful conclusions.
I haven't found a clear answer to RQ1 and RQ2.

## Page 10

> Third, code that inspects bytecode structure at runtime
> through the Reflection API may break after optimization: fu-
> sion changes the set of synthetic methods in a class, so, for ex-
> ample, an assertion on getDeclaredMethods().length
> stops holding. Fortunately, such runtime bytecode analysis is
> neither good practice nor popular.

- Do we have protection against reflection? Does our tool somehow prevent rewriting that touches reflection?

> Fourth, we fuse only operations whose argument is a
> lambda expression or a method reference. An operation re-
> ceiving an instance of a functional class, such as .map(new
> Square()), compiles to new, dup, and invokespecial
> instead of invokedynamic, and stays intact.

- Why?


## Conclusion

I like that the article is clearly a follow-up to the previous work, and it's clear that we cover more
cases, proved by experiments. That said, it's hard to read, due to undefined terminology and
disconnected text, and I'd suggest polishing the story in the later chapters. There is also no formal
proof that the proposed algorithm is safe and sound, only experimental evidence, and several of those
experiments and reported numbers are weak or under-explained. It's hard to rule out that the authors
shaped the benchmarks to flatter the results, and it's still unclear whether any real project would
receive a benefit from applying this tool — the number of Stream pipelines isn't that large and
arguably won't lead to significant improvements.


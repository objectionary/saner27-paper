// SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
// SPDX-License-Identifier: MIT
package dk.casa.streamliner.asm;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import org.objectweb.asm.ClassReader;
import org.objectweb.asm.ClassWriter;
import org.objectweb.asm.util.CheckClassAdapter;

/**
 * Applies the Streamliner transformation to the sabj25 benchmark
 * class, one benchmark method at a time, so that a failure on one
 * stream pipeline leaves all other pipelines optimized; rewrites
 * the class file in place and writes the names of successfully
 * transformed methods, one per line, to a report file.
 */
public final class TransformSabj25 {
    private TransformSabj25() {
    }

    public static void main(final String[] args) throws IOException {
        final Path clazz = Paths.get(args[0]);
        final String[] methods = args[1].split(",");
        final Path report = Paths.get(args[2]);
        byte[] bytes = Files.readAllBytes(clazz);
        final List<String> lines = new ArrayList<>(methods.length);
        for (final String method : methods) {
            try {
                final ClassReader reader = new ClassReader(bytes);
                final ClassWriter writer = new ClassWriter(ClassWriter.COMPUTE_FRAMES);
                reader.accept(
                    new InlineClassTransformer(
                        new CheckClassAdapter(writer),
                        new HashSet<>(Collections.singletonList(method))
                    ),
                    ClassReader.EXPAND_FRAMES
                );
                bytes = writer.toByteArray();
                lines.add(String.format("%s,ok", method));
                System.out.printf("Streamliner transformed %s%n", method);
            } catch (final Throwable ex) {
                lines.add(String.format("%s,%s", method, cause(ex)));
                System.out.printf("Streamliner failed on %s: %s%n", method, ex);
            }
        }
        Files.write(clazz, bytes);
        Files.write(report, String.join("\n", lines).getBytes(StandardCharsets.UTF_8));
    }

    private static String cause(final Throwable top) {
        Throwable deep = top;
        while (deep.getCause() != null) {
            deep = deep.getCause();
        }
        String text = deep.getMessage();
        if (text == null) {
            text = deep.getClass().getSimpleName();
        }
        return text.replaceAll("(?s)Error at instruction \\d+: ", "").replace(',', ';');
    }
}

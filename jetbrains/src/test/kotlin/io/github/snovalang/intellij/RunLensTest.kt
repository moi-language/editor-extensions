package io.github.snovalang.intellij

import io.github.snovalang.intellij.lsp.lensArgs
import java.nio.file.Path
import junit.framework.TestCase

class RunLensTest : TestCase() {
    fun testRunFileAndExactCase() {
        val main = Path.of("Main.moi")
        val tests = Path.of("Numbers.test.moi")
        assertEquals(listOf("run", main.toString()), lensArgs(main, false, null))
        assertEquals(listOf("test", tests.toString()), lensArgs(tests, true, null))
        assertEquals(listOf("test", tests.toString(), "--filter", "math/add two"), lensArgs(tests, true, "math/add two"))
        assertNull(lensArgs(main, true, null))
        assertNull(lensArgs(tests, true, "--help"))
    }
}

enum Starter {
    static let welcome = """
    #include <stdio.h>

    int main(void) {
        puts("Hello from C!");
        return 0;
    }
    """

    static let welcomeCpp = """
    #include <cstdio>
    #include <vector>

    int main() {
        const std::vector<int> numbers{1, 2, 3};
        std::printf("Hello from C++!");
        for (int number : numbers) {
            std::printf(" %d", number);
        }
        std::putchar('\\n');
        return 0;
    }
    """
}

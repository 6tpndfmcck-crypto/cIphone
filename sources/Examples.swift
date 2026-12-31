enum Starter {
    static let welcome = """
    #include <stdio.h>

    int main(void) {
        puts("Hello from C!");
        return 0;
    }
    """

    static let welcomeCpp = """
    #include <iostream>
    #include <vector>

    int main() {
        const std::vector<int> numbers{1, 2, 3};
        std::cout << "Hello from C++!";
        for (int number : numbers) {
            std::cout << ' ' << number;
        }
        std::cout << '\\n';
        return 0;
    }
    """
}

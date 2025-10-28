#include <iostream>
#include <vector>
#include <fstream>

#include "newton_ispc.h"

int main() {
    const int width = 800;
    const int height = 800;
    int n;

    std::cout << "Enter the degree n of the polynomial (e.g., 3 for z^3 - 1): ";
    std::cin >> n;

    std::vector<int> outbuffer(width * height);

    // Call the ISPC function (writes packed 0xRRGGBB into outbuffer)
    ispc::newton_ispc(width, height, n, outbuffer.data());

    // Save the output to a PPM file (P6 binary RGB)
    std::ofstream ofs("newton_fractal.ppm", std::ios::binary);
    ofs << "P6\n" << width << " " << height << "\n255\n";
    for (int i = 0; i < width * height; ++i) {
        int packed = outbuffer[i];
        unsigned char r = (packed >> 16) & 0xFF;
        unsigned char g = (packed >> 8) & 0xFF;
        unsigned char b = packed & 0xFF;
        ofs.put(static_cast<char>(r));
        ofs.put(static_cast<char>(g));
        ofs.put(static_cast<char>(b));
    }
    ofs.close();

    std::cout << "Fractal image saved to newton_fractal.ppm" << std::endl;
    return 0;
}
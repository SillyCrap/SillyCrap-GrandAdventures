// Offline companion to bake_hero_grooms.gd. Compile with a C++17 compiler
// and libjpeg-dev. No JPEG decoder, runtime hair simulation or plugin in game.
// Only add brightness variation within 8x8 blocks wholly inside the coat.
// Keep the source DC, both chroma planes and all other blocks intact.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <string>
#include <vector>
#include <jpeglib.h>

constexpr int size = 2048;

int main(int argc, char **argv) {
    if (argc != 4 || std::string(argv[1]) == argv[3]) {
        std::fprintf(stderr, "Usage: coat_luma source.jpg coat.grain output.jpg\n");
        return 1;
    }
    std::vector<unsigned char> grain(size * size);
    std::ifstream pattern(argv[2], std::ios::binary);
    if (!pattern.read(reinterpret_cast<char *>(grain.data()), grain.size()) ||
        pattern.peek() != EOF) return 1;

    FILE *input = std::fopen(argv[1], "rb");
    if (!input) return 1;
    jpeg_decompress_struct src{};
    jpeg_error_mgr in_error{}, out_error{};
    src.err = jpeg_std_error(&in_error);
    jpeg_create_decompress(&src);
    jpeg_stdio_src(&src, input);
    jpeg_save_markers(&src, JPEG_COM, 65535);
    for (int i = 1; i <= 15; ++i)
        if (i != 14) jpeg_save_markers(&src, JPEG_APP0 + i, 65535);
    if (jpeg_read_header(&src, TRUE) != JPEG_HEADER_OK ||
        src.image_width != size || src.image_height != size ||
        src.jpeg_color_space != JCS_YCbCr || src.data_precision != 8 ||
        src.comp_info[0].width_in_blocks != size / 8 ||
        src.comp_info[0].height_in_blocks != size / 8) {
        std::fprintf(stderr, "Expected a 2048 square YCbCr hero albedo.\n");
        return 1;
    }
    auto planes = jpeg_read_coefficients(&src);
    auto table = src.quant_tbl_ptrs[src.comp_info[0].quant_tbl_no];
    if (!planes || !table) return 1;
    // Orthonormal DCT basis. Quantize the *delta* using the source table.
    double basis[8][8];
    for (int k = 0; k < 8; ++k)
        for (int x = 0; x < 8; ++x)
            basis[k][x] = (k ? .5 : std::sqrt(.125)) * std::cos(std::acos(-1.) * (2*x+1)*k/16.);
    int touched = 0;
    for (int by = 0; by < size/8; ++by) {
        auto row = src.mem->access_virt_barray(reinterpret_cast<j_common_ptr>(&src), planes[0], by, 1, TRUE)[0];
        for (int bx = 0; bx < size/8; ++bx) {
            double horizontal[8][8]{};
            bool fur = true;
            for (int y = 0; y < 8; ++y) {
                const auto p = &grain[(8*by+y)*size + 8*bx];
                for (int x = 0; x < 8; ++x) {
                    if (!p[x]) fur = false;
                    for (int k = 0; k < 8; ++k)
                        horizontal[y][k] += (int(p[x])-128) * basis[k][x];
                }
            }
            if (!fur) continue;
            ++touched;
            for (int i = 1; i < 64; ++i) {
                double delta = 0;
                for (int y = 0; y < 8; ++y)
                    delta += horizontal[y][i%8] * basis[i/8][y];
                row[bx][i] = std::clamp<int>(row[bx][i] + std::lround(delta/table->quantval[i]), -1023, 1023);
            }
        }
    }
    std::printf("%d of 65536 luminance blocks eligible for coat fibers\n", touched);
    if (touched < 2000 || touched > 32000) return 1;
    FILE *output = std::fopen(argv[3], "wb");
    if (!output) return 1;
    jpeg_compress_struct dst{};
    dst.err = jpeg_std_error(&out_error);
    jpeg_create_compress(&dst);
    jpeg_stdio_dest(&dst, output);
    jpeg_copy_critical_parameters(&src, &dst);
    jpeg_write_coefficients(&dst, planes);
    for (auto marker = src.marker_list; marker; marker = marker->next)
        jpeg_write_marker(&dst, marker->marker, marker->data, marker->data_length);
    jpeg_finish_compress(&dst);
    jpeg_finish_decompress(&src);
    jpeg_destroy_compress(&dst);
    jpeg_destroy_decompress(&src);
    std::fclose(input);
    return std::fclose(output) == 0 ? 0 : 1;
}

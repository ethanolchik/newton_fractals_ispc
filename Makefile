build:
	ispc newton_fractal.ispc -o newton_ispc.o -h newton_ispc.h -O3
	g++ -std=c++17 -o newton_fractal main.cpp newton_ispc.o -O3 -lm

clean:
	rm -f newton_ispc.o newton_ispc.h

run: build
	./newton_fractal

.PHONY: build clean run
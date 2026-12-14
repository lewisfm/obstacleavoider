FILES = [
    "car.pal",
    "car.mem",
    "letters/*.mem",
    "Numbers/*.mem",
]

def main():
    for path in FILES:
        with open(path, "r") as file:
            numbers = [int(line, 2) for line in file]
        outfile = path.replace(".mem", ".sv")
        with open(outfile, "w"):
            pass # todoapio

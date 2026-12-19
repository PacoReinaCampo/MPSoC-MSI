###################################################################################
##                                            __ _      _     _                  ##
##                                           / _(_)    | |   | |                 ##
##                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |                 ##
##               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |                 ##
##              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |                 ##
##               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|                 ##
##                  | |                                                          ##
##                  |_|                                                          ##
##                                                                               ##
##                                                                               ##
##              MPSoC-MSI CPU                                                    ##
##              GHDL Netlist Generation                                          ##
##                                                                               ##
###################################################################################

###################################################################################
##                                                                               ##
## Copyright (c) 2018-2019 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Francisco Javier Reina Campo <pacoreinacampo@queenfield.tech>               ##
##                                                                               ##
###################################################################################

import re
import sys


# GHDL 1.0 maps the first element of a descending matrix to the low bits
# of the flattened bus. The synthesized logic expects port zero there.
slice_pattern = re.compile(r'wrap_(\w+) \((\d+)(?: downto (\d+))?\)')


def normalize(line):
    match = slice_pattern.search(line)
    if not match or " <= " not in line:
        return line

    name, high, low = match.groups()
    element = r'\b' + name + r' \( *\d+\)'
    if not re.search(element, line):
        return line

    # All MSI matrix ports are indexed from N-1 downto 0.
    if low is None:
        low = high
        # A one-bit TileLink sink still requires a vector on the output.
        if 'std_ulogic_vector(' in line:
            line = line.replace(match[0], f'wrap_{name} ({high} downto {low})')

    width = int(high) - int(low) + 1
    index = int(low) // width
    return re.sub(element, f'{name}({index})', line)


# Leave netlists with the correct port order unchanged.
netlist = sys.stdin.readlines()
reversed_ports = any(re.search(r'wrap_mst_priority \(2 downto 0\) <= std_logic_vector\(mst_priority \( *[1-9]\d*\)\)', line) for line in netlist)
sys.stdout.writelines(map(normalize, netlist) if reversed_ports else netlist)

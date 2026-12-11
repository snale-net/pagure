#!/bin/bash
#MIT License
#Copyright (c) 2024 [SNALE - French SAS Company - RCS 951 724 616]
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

#################################################################
#Group 4 : MPI
group=4
groupname[$group]="MPI librairies"

#OpenMPI 1.10.7
index=1
name["$group-$index"]=openmpi
version["$group-$index"]=1.10.7
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=https://www.open-mpi.org/software/ompi/v1.10/downloads/openmpi-1.10.7.tar.gz
filename["$group-$index"]=openmpi-1.10.7.tar.gz
dirname["$group-$index"]=openmpi-1.10.7
builder["$group-$index"]="configure"
#dependencies["$group-$index"]=""
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-mpi-cxx --without-ucx"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"
}

module-whatis \"$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"	

#OpenMPI 3.1.6
index=2
name["$group-$index"]=openmpi
version["$group-$index"]=3.1.6
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=https://download.open-mpi.org/release/open-mpi/v3.1/openmpi-3.1.6.tar.gz
filename["$group-$index"]=openmpi-3.1.6.tar.gz
dirname["$group-$index"]=openmpi-3.1.6
builder["$group-$index"]="configure"
#dependencies["$group-$index"]=""
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-mpi-cxx --disable-io-ompio"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"
}

module-whatis \"$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"

# Mpich 3.2.1
index=3
name["$group-$index"]=mpich
version["$group-$index"]=3.2.1
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=http://www.mpich.org/static/downloads/3.2.1/mpich-3.2.1.tar.gz
filename["$group-$index"]=mpich-3.2.1.tar.gz
dirname["$group-$index"]=mpich-3.2.1
builder["$group-$index"]="configure"
#dependencies["$group-$index"]=""
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-shared"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t${name["$group-$index"]} ${version["$group-$index"]}\"
}

module-whatis \"${name["$group-$index"]} ${version["$group-$index"]}\"

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"

# Mpich 3.3.2
index=4
name["$group-$index"]=mpich
version["$group-$index"]=3.3.2
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=http://www.mpich.org/static/downloads/3.3.2/mpich-3.3.2.tar.gz
filename["$group-$index"]=mpich-3.3.2.tar.gz
dirname["$group-$index"]=mpich-3.3.2
builder["$group-$index"]="configure"
#dependencies["$group-$index"]=""
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-shared"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"
}

module-whatis \"$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"

# mpi4py 3.0.3
index=5
name["$group-$index"]=mpi4py
version["$group-$index"]=3.0.3
constraints["$group-$index"]='pythonInterpreter != none &&  mpilib != none'
details["$group-$index"]="(MPI support for Python)"
url["$group-$index"]="https://files.pythonhosted.org/packages/ec/8f/bbd8de5ba566dd77e408d8136e2bab7fdf2b97ce06cab830ba8b50a2f588/mpi4py-3.0.3.tar.gz"
filename["$group-$index"]=mpi4py-3.0.3.tar.gz
dirname["$group-$index"]=mpi4py-3.0.3
builder["$group-$index"]="python"
dependencies["$group-$index"]="openmpi python"
dirinstall["$group-$index"]="python-modules/__MPI_LIB__/__COMPILO__"
args["$group-$index-intelmpi"]="CPP=\"mpiicc -E\" CC=mpiicc MPICC=mpiicc F77=ifort FC=mpiifort LDSHARED=\"mpiicc -shared\""
args["$group-$index-intel"]="LDSHARED=\"icc -shared\""
args["$group-$index"]=""
dirmodule["$group-$index"]="python-modules/__MPI_LIB__/__COMPILO__"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion
 
puts stderr \"\tPython MPI librairies\"
}
 
module-whatis \"Python MPI librairies\"

prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path PYTHONPATH $prefix/${dirinstall["$group-$index"]}/lib/$pythonInterpreter/site-packages
setenv PYTHONUSERBASE $prefix/${dirinstall["$group-$index"]}
"

#OpenMPI 4.1.6
index=6
name["$group-$index"]=openmpi
version["$group-$index"]=4.1.6
options["$group-$index"]=""
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=https://download.open-mpi.org/release/open-mpi/v4.1/openmpi-4.1.6.tar.gz
filename["$group-$index"]=openmpi-4.1.6.tar.gz
dirname["$group-$index"]=openmpi-4.1.6
builder["$group-$index"]="configure"
#dependencies["$group-$index"]=""
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-mpi-fortran --enable-shared --enable-static --enable-mpi-thread-multiple"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"
}

module-whatis \"$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"

# Dependencies
module load dependencies_modules

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"

# Variant avec ucx/pmi/pmix
index_base=6
index=7
declare_variant "$group" $index $index_base
options["$group-$index"]="+ucx+pmi+pmix"
details["$group-$index"]="(with ucx, pmi and pmix)"
dirinstall["$group-$index"]="${name["$group-$index"]}/ucx-pmi-pmix/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--with-ucx --with-pmi --enable-mpi-fortran --enable-shared --enable-static --enable-mpi-thread-multiple --with-pmix"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}-ucx-pmi-pmix"
update_modulefile "$group" $index $index_base

# OpenMPI 5.0.11
index=8
name["$group-$index"]=openmpi
version["$group-$index"]=5.0.11
options["$group-$index"]=""
constraints["$group-$index"]=""
details["$group-$index"]=""
url["$group-$index"]=https://download.open-mpi.org/release/open-mpi/v5.0/openmpi-5.0.11.tar.gz
filename["$group-$index"]=openmpi-5.0.11.tar.gz
dirname["$group-$index"]=openmpi-5.0.11
builder["$group-$index"]="configure"
dirinstall["$group-$index"]="${name["$group-$index"]}/__COMPILO__/${version["$group-$index"]}"
args["$group-$index"]="--enable-mpi-fortran --enable-shared --enable-static --enable-mpi-thread-multiple"
dirmodule["$group-$index"]="${name["$group-$index"]}/__COMPILO__"
modulefilename["$group-$index"]="${version["$group-$index"]}"
modulefile["$group-$index"]="#%Module1.0
proc ModulesHelp { } {
global dotversion

puts stderr \"\t$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"
}

module-whatis \"$(tr '[:lower:]' '[:upper:]' <<< ${name["$group-$index"]:0:1})${name["$group-$index"]:1} ${version["$group-$index"]}\"

# Dependencies
module load dependencies_modules

# Variables
prepend-path PATH $prefix/${dirinstall["$group-$index"]}/bin
prepend-path LD_LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path LIBRARY_PATH $prefix/${dirinstall["$group-$index"]}/lib
prepend-path MANPATH $prefix/${dirinstall["$group-$index"]}/share/man
prepend-path C_INCLUDE_PATH $prefix/${dirinstall["$group-$index"]}/include
prepend-path INCLUDE $prefix/${dirinstall["$group-$index"]}/include
prepend-path CPATH $prefix/${dirinstall["$group-$index"]}/include
setenv MPI_HOME $prefix/${dirinstall["$group-$index"]}/
setenv MPI_RUN $prefix/${dirinstall["$group-$index"]}/bin/mpirun
"

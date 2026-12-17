#!/bin/bash
#MIT License
#Copyright (c) 2024 [SNALE - French SAS Company - RCS 951 724 616]
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

basedir=`pwd`
maxGroup=0
maxFile=50

exec 3>&1 

#############################
# Utility
#############################
LOGFILE="${basedir}/pagure.log"
VERT="\\033[1;32m"
NORMAL="\\033[0;39m"
ROUGE="\\033[1;31m"
ROSE="\\033[1;35m"
BLEU="\\033[1;34m"
BLANC="\\033[0;02m"
BLANCLAIR="\\033[1;08m"
ORANGE="\\033[1;33m"
CYAN="\\033[1;36m"
GRIS="\\033[1;90m"
clear
rm -f $LOGFILE
function log(){
    if [ $1 == 0 ]
    then
      echo -e "[ $VERT OK $NORMAL ] " $2
      echo "[ OK ] " $2 >> $LOGFILE
    elif [ $1 == "warn" ]
    then
      echo -e "[ $ORANGE WARNING $NORMAL ] " $2
      echo "[ WARNING ] " $2 >> $LOGFILE
    elif [ $1 == "info" ]
    then
      echo -e "[ $BLEU INFO $NORMAL ] " $2
      echo "[ INFO ] " $2 >> $LOGFILE
    elif [ $1 == "debug" ]
    then
      echo -e "[ $GRIS DEBUG $NORMAL ] " $2
      echo "[ DEBUG ] " $2 >> $LOGFILE
    elif [ $1 == "step" ]
    then
      echo -e "[ $CYAN STEP $NORMAL ] " $2
      echo "[ STEP ] " $2 >> $LOGFILE
    elif [ $1 == "skip" ]
    then
      echo -e "[ $ROSE SKIP $NORMAL ] " $2
      echo "[ SKIP ] " $2 >> $LOGFILE
    elif [ $1 == "abort" ]
    then
      echo -e "[ $GRIS ABORT $NORMAL ] PAGURE aborted with status error" $2
      echo "[ ABORT ] Abort with status error" $2 >> $LOGFILE
     elif [ $1 == "fail" ]
    then
      echo -e "[ $ROUGE FAIL $NORMAL ] " $2
      echo "[ FAIL ] " $2 >> $LOGFILE
    elif [ $1 == "raw" ]
    then
      echo -e $2
      echo $2 >> $LOGFILE
    else
      echo -e "[ $ROUGE FAIL $NORMAL ]" $2
      echo "[ FAIL ]" $2 " - Return code " $1 >> $LOGFILE
    fi
}

# Execute module
function exec_module()
{
   module $1 &> module_exec  

   if [ ! -f "module_exec" ] ; then
     log fail "Execution of 'module $1' has failed"
     leave 100
   fi
   
   if [ $debug == "1" ]; then   
   	if [ "$(cat module_exec)" == "" ]; then	
   		log debug "Execution of 'module $1'"
   	else
   		log debug "Execution of 'module $1' returns '$(cat module_exec)'"
   	fi
   fi

   if [ "$1" != "purge" ]; then
       # La commande n'est pas une purge  
       isFailed=$(cat module_exec | grep -i 'ERROR\|erreur' -c)
       if (( $(echo "${isFailed} > 0.0" | bc -l) )) 
       then  
            log fail "Missing required dependency : $(cat module_exec). Please install it before"
       	leave 100
       fi  
   fi
   rm -f module_exec
}


# Quitter le script
function leave()
{
  ret="${PIPESTATUS[0]}"  
  if [[ "$ret" -ne "0" ]]; then
     log abort $ret
     exit $ret
  elif [ ! -z "$1" ]; then
  	if [ "$1" == "0" ] ; then
     		exit $1
  	fi
  	
  	log abort $1
     	exit $1
  fi   
}

# Comparer une version
# Returns 0 if $1 = $2
# Returns 1 if $1 > $2
# Returns 2 if $1 < $2     
function vercomp () {    	
    if [[ $1 == $2 ]]
    then
        echo "0"
        return
    fi
    local IFS=.
    local i ver1=($1) ver2=($2)
    # fill empty fields in ver1 with zeros
    for ((i=${#ver1[@]}; i<${#ver2[@]}; i++))
    do
        ver1[i]=0
    done
    for ((i=0; i<${#ver1[@]}; i++))
    do
        if [[ -z ${ver2[i]} ]]
        then
            # fill empty fields in ver2 with zeros
            ver2[i]=0
        fi
        if ((10#${ver1[i]} > 10#${ver2[i]}))
        then
            echo "1"
            return
        fi
        if ((10#${ver1[i]} < 10#${ver2[i]}))
        then
            echo "2"
            return
        fi
    done
    echo "0"
    return
}

eval_dsl() {
   local dsl="$1"

    # empty = true
    [[ -z "${dsl//[[:space:]]/}" ]] && return 0   

    IFS='&&' read -ra parts <<< "$dsl"

    local part var op val left r

    for part in "${parts[@]}"; do
        part=$(echo "$part" | xargs)
        [[ -z "$part" ]] && continue

        [[ "$part" =~ ^([a-zA-Z_][a-zA-Z0-9_]*)[[:space:]]*(==|!=|<=|>=|<|>)[[:space:]]*(.+)$ ]] || return 2

        var="${BASH_REMATCH[1]}"
        op="${BASH_REMATCH[2]}"
        val="${BASH_REMATCH[3]}"

        # remove quotes
        val="${val//\"/}"

        # normalize "none" (case-insensitive)
        shopt -s nocasematch
        if [[ "$val" == "none" ]]; then
            val=""
        fi
        shopt -u nocasematch

        left="${!var}"

        case "$op" in
            "==") [[ "$left" == "$val" ]] || return 1 ;;
            "!=") [[ "$left" != "$val" ]] || return 1 ;;

            "<")
                [[ "$(vercomp "$left" "$val")" == "2" ]] || return 1
                ;;

            ">")
                [[ "$(vercomp "$left" "$val")" == "1" ]] || return 1
                ;;

            "<=")
                r=$(vercomp "$left" "$val")
                [[ "$r" == "0" || "$r" == "2" ]] || return 1
                ;;

            ">=")
                r=$(vercomp "$left" "$val")
                [[ "$r" == "0" || "$r" == "1" ]] || return 1
                ;;
        esac
    done

    return 0
}

humanize_condition() {
     local dsl="$1"

    dsl="${dsl//&&/ AND }"

    dsl=$(echo "$dsl" \
        | sed 's/==/is/g' \
        | sed 's/>=/is greater or equal to/g' \
        | sed 's/<=/is lower or equal to/g' \
        | sed 's/</is lower than/g' \
        | sed 's/>/is greater than/g')

    echo "$dsl"
}

declare_variant() {
    local group="$1"
    local index="$2"
    local original_index="$3"   

    local key="$group-$index"
    local original="$group-$original_index"

    # Vérification de l'existence du paquet original
    if [[ -z "${name[$original]:-}" ]]; then
        echo "Erreur : paquet original '$original' introuvable" >&2
        return 1
    fi

    # Copie des informations communes
    name["$key"]="${name[$original]}"
    version["$key"]="${version[$original]}"
    details["$key"]="${details[$original]:-}"
    url["$key"]="${url[$original]:-}"
    filename["$key"]="${filename[$original]:-}"
    dirname["$key"]="${dirname[$original]:-}"
    builder["$key"]="${builder[$original]:-}"
    dependencies["$key"]="${dependencies[$original]:-}"
    configfilename["$key"]="${configfilename[$original]:-}"
   
    options["$key"]="${options[$original]:-}"
    constraints["$key"]="${constraints[$original]:-}"

    # Module file
    dirinstall["$key"]="${dirinstall[$original]}"
    dirmodule["$key"]="${dirmodule[$original]}"
    modulefile["$key"]="${modulefile[$original]}"
    modulefilename["$key"]="${modulefilename[$original]}"

    # Arguments de compilation
    [[ -v "args[$original]" ]] &&
        args["$key"]="${args["$original"]}"

    [[ -v "args[$original-intel]" ]] &&
        args["$key-intel"]="${args["$original-intel"]}"

    [[ -v "args[$original-intelmpi]" ]] &&
        args["$key-intelmpi"]="${args["$original-intelmpi"]}"

     [[ -v "args[$original-mpich]" ]] &&
        args["$key-mpich"]="${args["$original-mpich"]}"

     [[ -v "args[$original-openmpi]" ]] &&
        args["$key-openmpi"]="${args["$original-openmpi"]}"

    # Copie des configurations
    [[ -v "configfile[$original]" ]] &&
        configfile["$key"]="${configfile["$original"]}"

    [[ -v "configfile[$original-intel]" ]] &&
        configfile["$key-intel"]="${configfile["$original-intel"]}"

    [[ -v "configfile[$original-intelmpi]" ]] &&
        configfile["$key-intelmpi"]="${configfile["$original-intelmpi"]}"

     [[ -v "configfile[$original-mpich]" ]] &&
        configfile["$key-mpich"]="${configfile["$original-mpich"]}"

     [[ -v "configfile[$original-openmpi]" ]] &&
        configfile["$key-openmpi"]="${configfile["$original-openmpi"]}"
}

update_modulefile() {
    local group="$1"
    local index="$2"
    local original_index="$3"   

    local key="$group-$index"
    local original="$group-$original_index"

    # Vérification de l'existence du paquet original
    if [[ -z "${dirinstall["$original"]:-}" ]]; then
        log fail "Erreur : paquet original '$original' introuvable" >&2
        leave 1
    fi

    modulefile["$key"]="${modulefile["$original"]//${dirinstall["$original"]}/${dirinstall["$key"]}}"

}

# Create a build index
build_index() {
    local key
    for key in "${!name[@]}"; do
        map_pkg_key["${name[$key]}==${version[$key]}${options[$key]}"]="$key"
    done
}

package_exists() {
    local query="$1"
    query=$(echo "$query" | xargs)

    local spec

    # parse query
    local q_name="${query%%==*}"
    local q_ver="${query#*==}"

    # if query has no version part → match by name only
    if [[ "$query" != *"=="* ]]; then
        for spec in "${!map_pkg_key[@]}"; do
            spec=$(echo "$spec" | xargs)
            [[ "${spec%%==*}" == "$q_name" ]] && return 0
        done
        return 1
    fi

    # remove options from query version
    q_ver="${q_ver%%+*}"

    # scan all packages
    for spec in "${!map_pkg_key[@]}"; do
        spec=$(echo "$spec" | xargs)

        local name="${spec%%==*}"
        local ver_opts="${spec#*==}"
        local ver="${ver_opts%%+*}"

        if [[ "$name" == "$q_name" && "$ver" == "$q_ver" ]]; then
            return 0
        fi
    done

    return 1
}

get_package_key() {
    local query="$1"
    query=$(echo "$query" | xargs)

    local q_name="${query%%==*}"
    local q_ver=""
    local q_opts=""
    local spec name ver base_ver opts
    local best_ver=""
    local best_key=""

    # Query with version
    if [[ "$query" == *"=="* ]]; then
        q_ver="${query#*==}"

        # Exact match first, including options
        for spec in "${!map_pkg_key[@]}"; do
            spec=$(echo "$spec" | xargs)

            if [[ "$spec" == "$query" ]]; then
                echo "${map_pkg_key[$spec]}"
                return 0
            fi
        done

        # Options specified: no approximate match
        if [[ "$q_ver" == *"+"* ]]; then
            return 1
        fi

        # Match numerical version, ignoring options
        for spec in "${!map_pkg_key[@]}"; do
            spec=$(echo "$spec" | xargs)

            name="${spec%%==*}"
            [[ "$name" == "$q_name" ]] || continue

            ver="${spec#*==}"
            base_ver="${ver%%+*}"

             # Exclude MPI variants when mpilib is none
            if [[ "$mpilib" == "none" && "$ver" == *"+mpi"* ]]; then
                continue
            fi

            if [[ "$base_ver" == "$q_ver" ]]; then
                echo "${map_pkg_key[$spec]}"
                return 0
            fi
        done

        return 1
    fi

    # Query with options but without version: netcdf+hdf5+mpi
    if [[ "$query" == *"+"* ]]; then
        q_name="${query%%+*}"
        q_opts="${query#*+}"

        for spec in "${!map_pkg_key[@]}"; do
            spec=$(echo "$spec" | xargs)

            name="${spec%%==*}"
            [[ "$name" == "$q_name" ]] || continue

            ver="${spec#*==}"
            base_ver="${ver%%+*}"
            opts="${ver#"$base_ver"}"

            # Exclude MPI variants when mpilib is none
            if [[ "$mpilib" == "none" && "$ver" == *"+mpi"* ]]; then
                continue
            fi

            # Match options exactly
            [[ "${opts#+}" == "$q_opts" ]] || continue

            # Keep the latest numerical version
            if [[ -z "$best_ver" ]] || \
               [[ "$base_ver" != "$best_ver" && \
                  "$(printf '%s\n' "$best_ver" "$base_ver" | sort -V | tail -n 1)" == "$base_ver" ]]; then
                best_ver="$base_ver"
                best_key="${map_pkg_key[$spec]}"
            fi
        done

        if [[ -n "$best_key" ]]; then
            echo "$best_key"
            return 0
        fi

        return 1
    fi

    # Query with name only: select highest version,
    # then prefer the variant with the fewest options
    local best_opts_count=0
    local opts_count

    for spec in "${!map_pkg_key[@]}"; do
        spec=$(echo "$spec" | xargs)

        name="${spec%%==*}"
        [[ "$name" == "$q_name" ]] || continue

        ver="${spec#*==}"
        base_ver="${ver%%+*}"
        opts="${ver#"$base_ver"}"

        # Exclude MPI variants when mpilib is none
        if [[ "$mpilib" == "none" && "$opts" == *"+mpi"* ]]; then
            continue
        fi

        # Count options (+hdf5+mpi = 2 options)
        opts_count=0
        if [[ -n "$opts" ]]; then
            opts_count=$(awk -F '+' '{print NF-1}' <<< "$opts")
        fi

        if [[ -z "$best_key" ]] || \
           [[ "$(printf '%s\n' "$best_ver" "$base_ver" | sort -V | tail -n 1)" == "$base_ver" && \
              "$base_ver" != "$best_ver" ]] || \
           [[ "$base_ver" == "$best_ver" && "$opts_count" -lt "$best_opts_count" ]]; then
            best_ver="$base_ver"
            best_opts_count="$opts_count"
            best_key="${map_pkg_key[$spec]}"
        fi
    done

    if [[ -n "$best_key" ]]; then
        echo "$best_key"
        return 0
    fi

    return 1
}

get_group_dependencies() {
    local group="$1"
    local dependency key

    for dependency in "${initial_deps[@]}"; do
        key=$(get_package_key "$dependency") || continue

        if [[ "$key" == "$group-"* ]]; then
            printf '%s' "$key"
            return 0
        fi
    done

    return 1
}

get_dependencies_recursive() {
    local pkg_key="$1"
    local dep
    local key
    local result
    local -a dep_keys=()

    [[ -z "$pkg_key" ]] && return 0

    [[ -n "${visited_packages[$pkg_key]+x}" ]] && return 0
    visited_packages["$pkg_key"]=1

    for dep in ${dependencies[$pkg_key]}; do
        dep=${dep//__MPI_DEP__/$mpidep}

        [[ -z "$dep" ]] && continue       

        result=$(get_package_key "$dep") || {
            log fail  "Unable to find dependency: $dep"
            return 1
        }

        [[ -z "$result" ]] && {
            log fail "Unable to find dependency: $dep" >&2
            return 1
        }

        mapfile -t dep_keys <<< "$result"

        for key in "${dep_keys[@]}"; do
            [[ -z "$key" ]] && continue 
          
            # On construit les dépendances pour modules            
            dependencies_module["$pkg_key"]+="${dirmodule[$key]}/${modulefilename[$key]} "          

            get_dependencies_recursive "$key" || return 1
        done
    done

    # Add package AFTER its dependencies
    if [[ -z "${seen_libs[$pkg_key]+x}" ]]; then
        seen_libs["$pkg_key"]=1
        libToInstall+=("$pkg_key")
    fi
}

get_version_from_filter() {
    local pkg_name="$1"
    local pkg_list="$2"
    local pkg

    pkg_list="${pkg_list//,/ }"

    for pkg in $pkg_list; do
        if [[ "$pkg" == "$pkg_name=="* ]]; then
            pkg="${pkg#"$pkg_name"==}"
            echo "${pkg%%+*}"
            return 0
        fi
    done

    return 1
}

find_key_by_group() {
    local group="$1"
    local array_name="${2:-libToInstall}"
    local key

    declare -n array="$array_name"

    for key in "${array[@]}"; do
        if [[ "$key" == "$group"-* ]]; then
            echo "$key"
            return 0
        fi
    done

    return 1
}

replace_key() {
    local old="$1"
    local new="$2"
    local i

    for i in "${!libToInstall[@]}"; do
        if [[ "${libToInstall[$i]}" == "$old" ]]; then
            libToInstall[$i]="$new"
            return 0
        fi
    done

    return 1
}

remove_key() {
    local target="$1"
    local -a new_array=()
    local item

    for item in "${libToInstall[@]}"; do
        [[ "$item" == "$target" ]] || new_array+=("$item")
    done

    libToInstall=("${new_array[@]}")
}

# Usage
usage()
{
	echo 'PAGURE 1.0 - compile your dependencies like a pilot -'
	echo 'PAGURE comes with ABSOLUTELY NO WARRANTY'
	echo 'Author: Fabien RETIF'
	echo 'Usage :'
	echo '  pagure.sh --list   To list all filters available'
	echo ' '	
	echo '  pagure.sh --prefix=PREFIX [--system=CLUSTER|SUSE|MINT|UBUNTU|CENTOS|FEDORA|MACOS] [--compiler=GNU|INTEL] [--mpi=openmpi|intelmpi|mpich] [--mpi-version=X.X] [--python-version=X.X] [--filter=NAME_OF_FILTER] [--module-dir=MODULE_DIR] [--mode=manual|auto|docker] [--force-reinstall=0|1] [--force-download=0|1] [--auto-remove=0|1] [--auto-install-mandatory=0|1] [--show-old-version=0|1] [--debug=0|1]'	
	echo ' '
}

# Liste des filtres
list()
{
	echo 'Filters list : '
	echo ' '
	for key in ${!filters[@]}; do
		echo ${key}
	done
}

# Chargement des filtres
declare -A filters
if [ -f "$basedir/include/filters.sh" ] ; then
	source $basedir/include/filters.sh
fi

# Traiter les arguments
forceDownload=0
forceReinstall=0
autoRemove=1
debug=0

if test $# -eq 0
then
	 usage
	 leave 0
fi

# On logge la commande
log raw "$0 $*"

positional=() 


# Initialisation
positional=()
forceReinstall=0
forceDownload=0
debug=0
autoRemove=0

# Parsing des arguments
while [[ $# -gt 0 ]]; do
    arg="$1"

    case "$arg" in

        -h* | --help)
            usage
            leave 0
            ;;

        -l* | --list)
            list
            leave 0
            ;;

        -p*=* | --prefix=*)
            prefix="${arg#*=}"
            shift
            ;;

        -system=* | --system=*)
            system="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -compiler=* | --compiler=*)
            compiler="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -mpi=* | --mpi=*)
            mpi="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -mpi-version=* | --mpi-version=*)
            mpiVersion="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -python-version=* | --python-version=*)
            pythonVersion="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -module-dir=* | --module-dir=*)
            moduleDir="${arg#*=}"
            shift
            ;;

        -filter=* | --filter=*)
            log fail "--filter argument not exists anymore, please use $0 install package_name"
            leave 1
            ;;

        -mode=* | --mode=*)
            mode="${arg#*=}"
            shift
            ;;

        -mode | --mode)
            if [[ $# -ge 2 && "$2" != -* ]]; then
                mode="$2"
                shift 2
            else
                log fail "Error: --mode requires a value"
                leave 1
            fi
            ;;

        -force-download=* | --force-download=*)
            forceDownload="${arg#*=}"
            shift
            ;;

        -force-download | --force-download)
            if [[ $# -ge 2 && "$2" != -* ]]; then
                forceDownload="$2"
                shift 2
            else
                log fail "Error: --force-download requires a value"
                leave 1
            fi
            ;;

        -reinstall | --reinstall)
            forceReinstall=1
            shift
            ;;

        --force-reinstall=*)
            forceReinstall="${arg#*=}"
            shift
            ;;

        -auto-remove=* | --auto-remove=*)
            autoRemove="$(echo "${arg#*=}" | awk '{print tolower($0)}')"
            shift
            ;;

        -auto-remove | --auto-remove)
            if [[ $# -ge 2 && "$2" != -* ]]; then
                autoRemove="$(echo "$2" | awk '{print tolower($0)}')"
                shift 2
            else
                log fail "Error: --auto-remove requires a value"
                leave 1
            fi
            ;;

        -debug | --debug)
            debug=1
            shift
            ;;

        --debug=*)
            debug="${arg#*=}"
            shift
            ;;

        *)
            positional+=("$arg")
            shift
            ;;

    esac
done


action="${positional[0]}"
package="${positional[1]}"


# Test l'action
 if [[ -z "$action" ]]; then
    log fail "Error: no action specified"
    #echo "Usage: $0 [options] <action> [package]"
    leave 1
elif [[ "$action" != "install" && "$action" != "remove" ]]; then
    log fail "Unsupported action: '$action'. Use 'install' or 'remove'"
    # echo "Usage: $0 [options] <action> [package]"
    leave 1
fi

# Tester le package
if [[ -z "$package" ]]; then
    log fail "Error: no package specified"
    #echo "Usage: $0 [options] <action> [package]"
    leave 1
fi

# 1. Tester le système
if [ -z "$system" ]; then
	systemOS=`echo "cluster" | awk '{print tolower($0)}'`	

elif [ "$system" == "cluster" ]; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`	

elif [ "$system" == "suse" ]; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`	

elif [ "$system" == "mint" ] ; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`

elif [ "$system" == "centos" ] ; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`

elif [ "$system" == "macos" ] ; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`

elif [ "$system" == "ubuntu" ] ; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`

elif [ "$system" == "fedora" ] ; then

	systemOS=`echo "$system" | awk '{print tolower($0)}'`

else
	log fail "Unable to decode argument '--system'. Accepted values : CLUSTER|SUSE|MINT|UBUNTU|CENTOS|FEDORA|MACOS" 
	leave 1
fi
log info "system is set to $systemOS"

# 2. Tester le prefix
if [ -z "$prefix" ]; then
prefix=`pwd`
while true; do 
	log raw "......................"
        log warn "You didn't specify a prefix argument. Default prefix is set to $prefix" 
	read -p "Do you wish to install softwares in this directory ? (y/n)" yn
        case $yn in
		[Yy]* ) break;;
		[Nn]* ) log info "Please use the --prefix argument" ; leave 0 ;;
		*) echo "Please answer yes or no." ;;
	esac
done
fi
log info "prefix is set to $prefix"

# 3. Tester le module-dir
if [ -z "$moduleDir" ]; then
	# On s'assure que le module dir est renseigné poru le mode cluster
	if [ "$systemOS" == "cluster" ]; then
		log fail "For cluster system, you have to specify the module dir path with --module-dir= (ex: /home/XXXX/privatemodules)"
		leave 8
	fi
	
	moduleDir="$prefix/Modules/local"
else	
	if [ -d "$moduleDir" ]; then
		log info "module dir is set to $moduleDir"
	else
		log fail "module dir path $moduleDir doesn't exists"
		leave 10
	fi
fi

# 4.1 Mode
if [ -z "$mode" ]; then
	mode="auto"
elif [ "${mode}" == "manual" ]; then
	mode="manual"
elif  [ "${mode}" == "auto" ]; then
	mode="auto"
elif  [ "${mode}" == "docker" ]; then
	mode="docker"
else
	log fail "Unable to decode argument '--mode'. Accepted values : manual|auto|docker"
	leave 1
fi
log info "Installation mode is set to $mode"

# 4.2 Force download
if [ -z "$forceDownload" ]; then
	forceDownload=0
elif [ "${forceDownload}" == "0" ]; then
	forceDownload=0
elif  [ "${forceDownload}" == "1" ]; then
	forceDownload=1
else
	log fail "Unable to decode boolean for argument force-download : '${forceDownload}'" 
	leave 1
fi
log info "Force to download is set to $forceDownload"

# 4.3 Force reinstall
if [ -z "$forceReinstall" ]; then
	forceReinstall=0
elif [ "${forceReinstall}" == "0" ]; then
	forceReinstall=0
elif  [ "${forceReinstall}" == "1" ]; then
	forceReinstall=1
	if  [ "${mode}" == "auto" ]; then
		log warn "You are in automatic mode and you will reinstall all the libraries"
	fi
else
	log fail "Unable to decode boolean for argument force-reinstall : '${forceReinstall}'" 
	leave 1
fi
log info "Force to reinstall is set to $forceReinstall"

# 4.4 Auto remove
if [ -z "$autoRemove" ]; then
	autoRemove=0
elif [ "${autoRemove}" == "0" ]; then
	autoRemove=0
elif  [ "${autoRemove}" == "1" ]; then
	autoRemove=1
else
	log fail "Unable to decode boolean for argument auto-remove : '${autoRemove}'" 
	leave 1
fi
log info "Auto-remove is set to $autoRemove"


# 5. Chargement des logiciels
declare -A groupname
declare -A name
declare -A version
declare -A options
declare -A constraints
declare -A mandatory
declare -A details
declare -A url
declare -A filename
declare -A dirname
declare -A configfile
declare -A configfilename
declare -A patch_01
declare -A patchfile_01
declare -A patch_02
declare -A patchfile_02
declare -A patch_03
declare -A patchfile_03
declare -A patch_04
declare -A patchfile_04
declare -A builder
declare -A dependencies
declare -A dependencies_module
declare -A dirinstall
declare -A args
declare -A dirmodule
declare -A modulefilename
declare -A modulefile
declare -A map_pkg_key
libToInstall=()
declare -A visited_packages=()
declare -A seen_libs=()

for f in `find $basedir/include/group/ -regextype egrep -regex '.*/([1-9]|[0-9]{3}).*.sh'`; do   
    maxGroup=$((maxGroup+1))  
    source $f   
done

build_index

# 5. Rechercher la lib
if pkg_key=$(get_package_key "$package"); then   
    filter_string=${dependencies[$pkg_key]}
else
	log fail "The package '$package' is not found in the available packages supported by PAGURE. Please contact the support to add it" 
	leave 1	
fi

# 8. Récupérer la version du compilateur
if [ -z "$compiler" ] || [ ! -z "$compiler" -a "$compiler" == "gnu" ]
then
	if ! [ -x "$(command -v gcc)" ] ; then
		log fail "Unable to find suitable GNU compilers (gcc not found)" 
		leave 1
	fi
	CC_VERSION=$(gcc --version | sed -n 's/^.*\s\([0-9]*\)\.\([0-9]*\)[\.0-9]*[\s]*.*/\1.\2/p')
    CXX_VERSION=$(g++ --version | sed -n 's/^.*\s\([0-9]*\)\.\([0-9]*\)[\.0-9]*[\s]*.*/\1.\2/p')
    FC_VERSION=$(gfortran --version | sed -n 's/^.*\s\([0-9]*\)\.\([0-9]*\)[\.0-9]*[\s]*.*/\1.\2/p')  
    compiler="gnu"
	compilo=gcc${CC_VERSION//.}
	export CC=gcc
	export CXX=g++
	export F77=gfortran
	export F90=gfortran
	export FC=gfortran	
	log info "compiler is set to GNU ${CC_VERSION}"

elif [ ! -z "$compiler" -a "$compiler" == "intel" ]
then
	if ! [ -x "$(command -v icc)" ] ; then
		log fail "Unable to find suitable Intel compilers (icc not found). Maybe you forgot to load the Intel compiler module before running PAGURE ?" 
		leave 1
	fi
	CC_VERSION=$(icc --version | grep ^icc | sed 's/^[a-z]*\s.[A-Z]*.\s//g')
    CXX_VERSION=$(icpc --version | grep ^icpc | sed 's/^[a-z]*\s.[A-Z]*.\s//g')
    FC_VERSION=$(ifort --version | grep ^ifort | sed 's/^[a-z]*\s.[A-Z]*.\s//g')
	compilo=icc${CC_VERSION:0:2}
	export CC=icc
	export CXX=icpc
	export F77=ifort
	export F90=ifort
	export FC=ifort	
	log info "compiler is set to INTEL ${CC_VERSION:0:2}"
else
	log fail "Unable to decode argument '--compiler'. Accepted values : GNU|INTEL" 
	leave 1
fi

if [[ $(vercomp ${CC_VERSION:0:3} ${CXX_VERSION:0:3}) != 0 ]] || [[ $(vercomp ${CC_VERSION:0:3} ${FC_VERSION:0:3}) != 0 ]]; then
	log fail "C / C++ / Fortran compilers have different version: ${CC_VERSION} / ${CXX_VERSION} / ${FC_VERSION}" 
	#leave 1
fi

# Fix for GNU 10
if [[ $compiler == "gnu" ]] && [[ $(vercomp ${CC_VERSION} 10.0) != 2 ]]; then # only GNU>=10.0			
	export FFLAGS="-fallow-argument-mismatch"
	export FCFLAGS="-fallow-argument-mismatch"	
fi

# Resolve dependencies
declare -a initial_deps
IFS=$' \t\n' read -ra initial_deps <<< "${dependencies[$pkg_key]}"

# On vérifie le MPI
installedMPI=0
if [ -z "$mpi" ]; then

   if original_mpi_key=$(get_group_dependencies 4) ||
   [[ "${dependencies[$pkg_key]}" == *__MPI_DEP__* ]]; then

        # On doit installer un MPI
        if [[ -z "$original_mpi_key" ]]; then
            # Aucun MPI n'est sélectioné dans les dépendances, on installe openmpi
            original_mpi_key=$(get_package_key "openmpi")
        fi

        mpi=${name[$original_mpi_key]} 
      
        if [ -z "$mpiVersion" ]; then    
            mpiVersion=${version[$original_mpi_key]}
            mpiOptions=${options[$original_mpi_key]}
        fi 

        mpiSuffix=""
        [[ -n "$mpiVersion" ]] && mpiSuffix="==$mpiVersion$mpiOptions"
        mpidep=$mpi$mpiSuffix  

        if [ "$mpi" == "openmpi" ] ; then
            mpilib="openmpi$(echo $mpiVersion | tr -d . | cut -c1-3)"
	        export MPICC=mpicc
	        export MPIF77=mpif90
	        export MPIFC=mpif90
	        export MPIF90=mpif90
	        export MPICXX=mpic++

        elif [ "$mpi" == "mpich" ] ; then
            mpilib="mpich$(echo $mpiVersion | tr -d . | cut -c1-3)"
	        export MPICC=mpicc
	        export MPIF77=mpif90
	        export MPIFC=mpif90
	        export MPIF90=mpif90
	        export MPICXX=mpic++
	        
	        unset F90 
	        unset F90FLAGS	
        fi
    
    else
        mpilib="none" 
        mpidep=""
    fi

elif [ "$mpi" == "openmpi" ]; then

    if [ -x "$(command -v mpicc)" ] ; then
    	installedMPI=1
    	mpiVersion=$(mpirun --version | grep 'Open MPI' | sed 's/^.*\s\([0-9\.]*\)/\1/g') 
        mpiSuffix=""
        [[ -n "$mpiVersion" ]] && mpiSuffix="==$mpiVersion$mpiOptions"
        mpidep=""	

	    if [ $debug == "1" ]; then  
		    log debug "We detect a previous installation of OpenMPI"
	    fi

        mpilib="openmpi$(echo $mpiVersion | tr -d . | cut -c1-3)"
	    export MPICC=mpicc
	    export MPIF77=mpif90
	    export MPIFC=mpif90
	    export MPIF90=mpif90
	    export MPICXX=mpic++

     elif original_mpi_key=$(get_group_dependencies 4) ||
        [[ "${dependencies[$pkg_key]}" == *__MPI_DEP__* ]]; then        

        # On doit installer un MPI
        if [[ -z "$original_mpi_key" ]]; then
            # Aucun MPI n'est sélectioné dans les dépendances, on installe openmpi
            original_mpi_key=$(get_package_key "openmpi")
       elif [[ "${name[$original_mpi_key]}" != "$mpi" ||
        ( -n "$mpiVersion" && "${version[$original_mpi_key]}" != "$mpiVersion" ) ]]; then
            # We detect a different MPI provider
            new_mpiSuffix=""
            [[ -n "$mpiVersion" ]] && new_mpiSuffix="==$mpiVersion"
            new_mpi_key=$(get_package_key "$mpi$new_mpiSuffix")
            for i in "${!initial_deps[@]}"; do
                [[ "${initial_deps[$i]}" == "${name[$original_mpi_key]}" ]] && initial_deps[$i]="$mpi$new_mpiSuffix"
            done         
            original_mpi_key=$new_mpi_key
        fi 
       
        mpiVersion=${version[$original_mpi_key]}
        mpiOptions=${options[$original_mpi_key]}
        mpiSuffix=""
        [[ -n "$mpiVersion" ]] && mpiSuffix="==$mpiVersion$mpiOptions"
        mpidep=$mpi$mpiSuffix   

        mpilib="openmpi$(echo $mpiVersion | tr -d . | cut -c1-3)"
	    export MPICC=mpicc
	    export MPIF77=mpif90
	    export MPIFC=mpif90
	    export MPIF90=mpif90
	    export MPICXX=mpic++    
    else
        log warn "You select mpi with Openmpi but OpenMPI is not required for the package"
        mpilib="none" 
        mpidep=""
    fi 

elif [ "$mpi" == "intelmpi" ] ; then        

    if ! [ -x "$(command -v mpiicc)" ] ; then
		log fail "Unable to find suitable Intel MPI compilers (mpiicc not found). Maybe you forgot to load the Intel MPI module before running PAGURE ?" 
		leave 1
    fi  
    
    installedMPI=1 
    mpiVersion=$(mpirun --version | grep ^Intel | sed 's/^.*Version\s\([0-9\.]*\)\s.*/\1/g') 
    mpidep=""
    log warn "When using Intel MPI, --mpi-version argument is ignored. Detected version is $mpiVersion" 

	mpilib="intel$(echo $mpiVersion | tr -d . | cut -c1-4)"
	export MPICC=mpiicc
	export MPIF77=mpiifort
	export MPIFC=mpiifort
	export MPIF90=mpiifort
	export MPICXX=mpiicpc

elif [ "$mpi" == "mpich" ] ; then

     if [ -x "$(command -v mpicc)" ] ; then
    	installedMPI=1
    	mpiVersion=$(mpirun --version | grep 'MPICH' | sed 's/^.*\s\([0-9\.]*\)/\1/g') 
        mpiSuffix=""
        [[ -n "$mpiVersion" ]] && mpiSuffix="==$mpiVersion$mpiOptions"    
        mpidep=""	

	    if [ $debug == "1" ]; then  
		    log debug "We detect a previous installation of MPICH"
	    fi

        mpilib="mpich$(echo $mpiVersion | tr -d . | cut -c1-3)"
	    export MPICC=mpicc
	    export MPIF77=mpif90
	    export MPIFC=mpif90
	    export MPIF90=mpif90
	    export MPICXX=mpic++
	    
	    unset F90 
	    unset F90FLAGS	

     elif original_mpi_key=$(get_group_dependencies 4) ||
        [[ "${dependencies[$pkg_key]}" == *__MPI_DEP__* ]]; then

        # On doit installer un MPICH
        if [[ -z "$original_mpi_key" ]]; then
            # Aucun MPI n'est sélectioné dans les dépendances, on installe MPICH
            original_mpi_key=$(get_package_key "mpich")
        elif [[ "${name[$original_mpi_key]}" != "$mpi" ||
        ( -n "$mpiVersion" && "${version[$original_mpi_key]}" != "$mpiVersion" ) ]]; then
            # We detect a different MPI
            new_mpiSuffix=""
            [[ -n "$mpiVersion" ]] && new_mpiSuffix="==$mpiVersion"
            new_mpi_key=$(get_package_key "$mpi$new_mpiSuffix")
            for i in "${!initial_deps[@]}"; do
                [[ "${initial_deps[$i]}" == "${name[$original_mpi_key]}" ]] && initial_deps[$i]="$mpi$new_mpiSuffix"
            done           
            original_mpi_key=$new_mpi_key
        fi 
       
         
        mpiVersion=${version[$original_mpi_key]}
        mpiOptions=${options[$original_mpi_key]}
        mpiSuffix=""
        [[ -n "$mpiVersion" ]] && mpiSuffix="==$mpiVersion$mpiOptions"
        mpidep=$mpi$mpiSuffix 

	    mpilib="mpich$(echo $mpiVersion | tr -d . | cut -c1-3)"
	    export MPICC=mpicc
	    export MPIF77=mpif90
	    export MPIFC=mpif90
	    export MPIF90=mpif90
	    export MPICXX=mpic++
	    
	    unset F90 
	    unset F90FLAGS	
    else
        log warn "You select mpi with MPICH but OpenMPI is not required for the package"
        mpilib="none" 
        mpidep=""
    fi 
	
else   
    log fail "Unable to decode argument '--mpi'. Accepted values : openmpi|intelmpi|mpich" 
	leave 1	
fi

if [ "$mpilib" == "none" ]; then  
    log warn "No MPI library"  
else
    log info "MPI library is set to $mpilib"
fi

log raw "......................"

if [[ "$action" == "remove" ]]; then

    # 3. Récupérer l'index du package
    index=$pkg_key
 
	while true; do
        read -r -p "Are you sure to remove ${name[$index]} ${version[$index]} ${options[$index]} ${details[$index]}? (y/n) " yn

        case "$yn" in
            [Yy]*)
                break
                ;;
            [Nn]*)
                log info "Operation was cancelled"
                leave 0
                ;;
            *)
                echo "Please answer yes or no."
                ;;
        esac
    done

    # On replace avec les valeurs dynamiques 
    dirinstall["$index"]=${dirinstall["$index"]//__COMPILO__/$compilo}
    dirinstall["$index"]=${dirinstall["$index"]//__MPI_LIB__/$mpilib}
    dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_VERSION__/$pythonVersion}
    dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
    dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_LIB__/$pythonlib}

    dirmodule["$index"]=${dirmodule["$index"]//__COMPILO__/$compilo}
    dirmodule["$index"]=${dirmodule["$index"]//__MPI_LIB__/$mpilib}
    dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_VERSION__/$pythonVersion}
    dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
    dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_LIB__/$pythonlib}    

    # 4. Vérifier et supprimer le répertoire d'installation
    if [[ -n "${dirinstall[$index]}" ]]; then
        install_dir="$prefix/${dirinstall[$index]}"

        log debug "Removing directory '$install_dir'"
        rm -rf -- "$install_dir" || {
            log fail "Unable to remove directory '$install_dir'"
            leave 1
        }
    fi

    # 5. Supprimer le fichier module s'il existe
    module_file="$moduleDir/${dirmodule[$index]}/${modulefilename[$index]}"

    if [[ -f "$module_file" ]]; then
        log debug "Removing module file '$module_file'"
        rm -f -- "$module_file" || {
            log fail "Unable to remove module file '$module_file'"
            leave 1
        }
    fi

    log info "Package '${name["$index"]} ${version["$index"]} ${options["$index"]}' successfully removed."
    leave 0

fi

log info "Resolving dependencies..."

mapfile -t initial_keys < <(
    for dependency in "${initial_deps[@]}"; do
        get_package_key "${dependency//__MPI_DEP__/$mpidep}"
    done
)

for dep_key in "${initial_keys[@]}"; do
    [[ -z "$dep_key" ]] && continue

    if ! get_dependencies_recursive "$dep_key"; then       
        leave 1
    fi

    if [[ -z "${seen_libs[$dep_key]+x}" ]]; then
        seen_libs["$dep_key"]=1
        libToInstall+=("$dep_key")
    fi

    dependencies_module["$pkg_key"]+="${dirmodule[$dep_key]}/${modulefilename[$dep_key]} " 
    
done
libToInstall+=("$pkg_key") 

#for key in "${!libToInstall[@]}"; do
#   echo "$key => ${libToInstall[$key]}"  
#done 

# Detection de Python
installedPython=0
if original_python_key=$(find_key_by_group 1); then
    
    # On a détecté un python à installer
    pythonVersion=${version[$original_python_key]} 

    if hash python 2>/dev/null; then
		python --version &> version_test
		installed_pythonVersion=$(cat version_test | sed -n 's/^[A-Z][a-z]*\s\([0-9]\.[0-9]*\).*/\1/p')
		rm -f version_test

        if [ "$installed_pythonVersion" == "$pythonVersion" ] ; then 
            # On a détecté un python avec la même version installé, on supprime l installation
            remove_key "$original_python_key"		    
            if [ $debug == "1" ]; then  
                log debug "We detect a previous installation of 'python${pythonVersion}' so we removed its installation"
            fi 
        fi

		pythonInterpreter=python${pythonVersion}
		installedPython=1
        pythonlib="py$(echo $pythonVersion | tr -d . | cut -c1-3)"		

    elif hash python${pythonVersion} 2>/dev/null
    then    
	    pythonInterpreter=python${pythonVersion}
	    installedPython=1
        pythonlib="py$(echo $pythonVersion | tr -d . | cut -c1-3)"	    
       
        # On a détecté un python avec la même version installé, on supprime l installation
        remove_key "$original_python_key"		    
        if [ $debug == "1" ]; then  
            log debug "We detect a previous installation of 'python${pythonVersion}' so we removed its installation"
        fi             
    else	   
        new_python_key=$(get_package_key "python==$pythonVersion")

        if [[ $installedPython -eq 0 ]] && package_exists "python==$pythonVersion" && [[ "$original_mpi_key" != "$new_mpi_key" ]]; then
            # On a détecté un python différent de celui spécifié initialement, on remplace la version de Python
            replace_key "$original_python_key" "$new_python_key"
        elif [[ $installedPython -eq 0 ]] && ( ! package_exists "python==$pythonVersion" || [[ "$original_mpi_key" != "$new_mpi_key" ]] ); then
            log fail "'python==$pythonVersion' is not installed and we can't install it with PAGURE. Please install it before or load the appropriate module."
            leave 1
        fi

        pythonInterpreter=python${pythonVersion}
        pythonlib="py$(echo $pythonVersion | tr -d . | cut -c1-3)"        
    fi

    log info "Python interpreter is set to $pythonInterpreter"
  
fi 	 

# 7. Installation des paquets système
if [ ! "$systemOS" == "cluster" ] && [ ! "$mode" == "docker" ]
then
	log raw "......................"
	while true; do
		read -p "Do you wish to install system packages (root acces is required) ? (y/n)" yn
		case $yn in
		        [Yy]* )
	log step "Install System packages (root acces is required)"
	
	if [ -f "$basedir/include/group/0-system-$systemOS.sh" ] ; then
		source $basedir/include/group/0-system-$systemOS.sh
	else
		log fail "Unable to find the specific file for $systemOS" 
		leave 1
	fi

	log 0 "Install System packages"
	break;;
		        [Nn]* )
		        log skip "We skip the system packages installation"
		        break ;;
		        *) echo "Please answer yes or no." ;;
		esac
	done	
fi

log raw "......................"

# 10. Créer le répertoire dédié aux logiciels & librairies
if [ ! -d "$prefix" ] ; then mkdir $prefix 2>&1 >&3 | tee -a $LOGFILE && leave ; fi
if [ ! -d "$prefix/src" ] ; then mkdir $prefix/src 2>&1 >&3 | tee -a $LOGFILE && leave ; fi
if [ ! -d "$prefix/tgz" ] ; then mkdir $prefix/tgz 2>&1 >&3 | tee -a $LOGFILE && leave ; fi
log 0 "Make dir prefix"

# 11. Installation du gestionnaire d'environnement Modules
if [ ! "$systemOS" == "cluster" ]
then
	if ! hash module 2>/dev/null
	then
		if [ ! -d "$prefix/Modules" ]
		then
			log info "Install Modules -- Software Environment Management"
			cd $prefix/tgz
			if [ ! -f "modules-5.0.1.tar.gz" -o $forceDownload == "1" ]; then
			wget https://github.com/cea-hpc/modules/archive/refs/tags/v5.0.1.tar.gz -O modules-5.0.1.tar.gz
			fi
			tar xvfz modules-5.0.1.tar.gz -C../src
			cd ../src/modules-5.0.1
			./configure --prefix=$prefix/Modules
			make 2>&1 >&3 | tee -a $LOGFILE && leave
			make install 2>&1 >&3 | tee -a $LOGFILE && leave
			mkdir $prefix/Modules/local
			echo "module use --append $prefix/Modules/local" >> $prefix/Modules/etc/initrc
			echo "source $prefix/Modules/init/bash" >> ~/.bashrc
		fi

		source $prefix/Modules/init/bash
		log 0 "Install Modules -- Software Environment Management"
	else	
		log info "Modules -- Software Environment Management is already installed"
	fi
else
    # On teste si les modules pré-chargés sont correctement chargés
    exec_module "-t list"
    # On charge le module privé
    #exec_module "load use.own"
    # On sauvegarde le module list actuel pour le rajouter aux dépendences   	
    module -t list > module_list 2>&1	
    sed -i -e 's/(default)//' module_list
    sed -i -e 's/Currently Loaded Modulefiles://' module_list 
    sed -i -e 's/No Modulefiles Currently Loaded.//' module_list 
    sed -i -e 's/No modules loaded//' module_list 
    moduleList=`awk '{for (i=1; i<=NF; i++)printf("%s ",$i);}' module_list`
	if [[ ! -z "$moduleList" && $debug == "1" ]]; then
	    log debug "Previous loaded modules are $moduleList"
	fi
	rm module_list
fi

# 12. Création du module python-modules
# Si on a déjà un python installé
if [ "$installedPython" == "1" ] || [ ! -z "$pythonVersion" ]; then # only-if-Python
 
	if [ ! -f "$moduleDir/python-modules/$compilo/${pythonVersion}" -o $forceReinstall == "1" ]
	then
		if [ $debug == "1" ]; then  
			log debug "Installation of 'python-modules/$compilo/${pythonVersion}'"
		fi
		if [ ! -d "$moduleDir/python-modules/$compilo" ] ; then mkdir -p "$moduleDir/python-modules/$compilo" 2>&1 >&3 | tee -a $LOGFILE && leave; fi
    		pymodulefile="#%Module1.0
proc ModulesHelp { } {
global dotversion
 
puts stderr \"\tPython libraries\"
}
 
module-whatis \"Python libraries\"

prepend-path PATH $prefix/python-modules/$compilo/bin
prepend-path C_INCLUDE_PATH $prefix/python-modules/$compilo/include/$pythonInterpreter
prepend-path INCLUDE $prefix/python-modules/$compilo/include/$pythonInterpreter
prepend-path CPATH $prefix/python-modules/$compilo/include/$pythonInterpreter
prepend-path PKG_CONFIG_PATH $prefix/python-modules/$compilo/lib/pkgconfig
prepend-path PYTHONPATH $prefix/python-modules/$compilo/lib/$pythonInterpreter/site-packages
setenv PYTHONUSERBASE $prefix/python-modules/$compilo
"
    		echo $"${pymodulefile}" > $moduleDir/python-modules/$compilo/${pythonVersion}   
	fi
fi  # end-only-if-Python

log raw "......................"
# 14. Afficher les librairies à installer
if [ "${libToInstall}" != "none" ]
then		
	log info "The following libraries are pre-selected to be installed :"

	for element in "${libToInstall[@]}"
	do			
		# Check constraints
		if ! eval_dsl "${constraints["$element"]}"; then
			log fail "Library '${name["$element"]}==${version["$element"]}' does not meet the requirements '$(humanize_condition "${constraints["$element"]}")'. Check the compiler / MPI lib / Python."
			leave 1
		fi	      
						
		log info "${name["$element"]} ${version["$element"]} ${options["$element"]} ${details["$element"]}"
	done	
else
	log info "No filter was selected. All libraries are pre-selected to be installed."
fi

function install()
{
	index=$1    
	
	if [[ ! -z "${name["$index"]}" ]]
	then				
		log raw "......................"
		while true; do		
			
			if [[ $mode == "auto" || $mode == "docker" ]]; then
				yn="y"
			else
				read -p "Do you wish to install ${name["$index"]} ${version["$index"]} ${details["$index"]} ? (y/n) " yn
			fi
			
			case $yn in
				[Yy]* )	
				
				# On vide les dépendances
				exec_module "purge"

                # On replace avec les valeurs dynamiques              
                dependencies_module["$index"]=${dependencies_module["$index"]//__COMPILO__/$compilo}
                dependencies_module["$index"]=${dependencies_module["$index"]//__MPI_LIB__/$mpilib}
                dependencies_module["$index"]=${dependencies_module["$index"]//__MPI_MODULE__/$mpi_dep}
                dependencies_module["$index"]=${dependencies_module["$index"]//__PYTHON_VERSION__/$pythonVersion}
                dependencies_module["$index"]=${dependencies_module["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                dependencies_module["$index"]=${dependencies_module["$index"]//__PYTHON_LIB__/$pythonlib}                

                configfile["$index"]=${configfile["$index"]//__COMPILO__/$compilo}
                configfile["$index"]=${configfile["$index"]//__MPI_LIB__/$mpilib}
                configfile["$index"]=${configfile["$index"]//__PYTHON_VERSION__/$pythonVersion}
                configfile["$index"]=${configfile["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                configfile["$index"]=${configfile["$index"]//__PYTHON_LIB__/$pythonlib}   

                patch_01["$index"]=${patch_01["$index"]//__COMPILO__/$compilo}
                patch_01["$index"]=${patch_01["$index"]//__MPI_LIB__/$mpilib}
                patch_01["$index"]=${patch_01["$index"]//__PYTHON_VERSION__/$pythonVersion}
                patch_01["$index"]=${patch_01["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                patch_01["$index"]=${patch_01["$index"]//__PYTHON_LIB__/$pythonlib}   

                patch_02["$index"]=${patch_02["$index"]//__COMPILO__/$compilo}
                patch_02["$index"]=${patch_02["$index"]//__MPI_LIB__/$mpilib}
                patch_02["$index"]=${patch_02["$index"]//__PYTHON_VERSION__/$pythonVersion}
                patch_02["$index"]=${patch_02["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                patch_02["$index"]=${patch_02["$index"]//__PYTHON_LIB__/$pythonlib}   

                patch_03["$index"]=${patch_03["$index"]//__COMPILO__/$compilo}
                patch_03["$index"]=${patch_03["$index"]//__MPI_LIB__/$mpilib}
                patch_03["$index"]=${patch_03["$index"]//__PYTHON_VERSION__/$pythonVersion}
                patch_03["$index"]=${patch_03["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                patch_03["$index"]=${patch_03["$index"]//__PYTHON_LIB__/$pythonlib}   

                patch_04["$index"]=${patch_04["$index"]//__COMPILO__/$compilo}
                patch_04["$index"]=${patch_04["$index"]//__MPI_LIB__/$mpilib}
                patch_04["$index"]=${patch_04["$index"]//__PYTHON_VERSION__/$pythonVersion}
                patch_04["$index"]=${patch_04["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                patch_04["$index"]=${patch_04["$index"]//__PYTHON_LIB__/$pythonlib} 

                combined_key="$index-$compiler-$mpi"
                compiler_key="$index-$compiler"
                mpi_key="$index-$mpi"              

                if [[ -n "$mpilib" && "$mpilib" != "none" && -n "${args[$combined_key]:-}" ]]; then
                    args["$index"]="${args[$combined_key]}"
                elif [[ -n "$mpilib" && "$mpilib" != "none" &&  -n "${args[$mpi_key]:-}" ]]; then
                    args["$index"]="${args[$mpi_key]}"
                elif [[ -n "${args[$compiler_key]:-}" ]]; then
                    args["$index"]="${args[$compiler_key]}"              
                else
                    args["$index"]="${args[$index]:-}"
                fi

                args["$index"]=${args["$index"]//__COMPILO__/$compilo}
                args["$index"]=${args["$index"]//__MPI_LIB__/$mpilib}
                args["$index"]=${args["$index"]//__PYTHON_VERSION__/$pythonVersion}
                args["$index"]=${args["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                args["$index"]=${args["$index"]//__PYTHON_LIB__/$pythonlib}                                       

                dirinstall["$index"]=${dirinstall["$index"]//__COMPILO__/$compilo}
                dirinstall["$index"]=${dirinstall["$index"]//__MPI_LIB__/$mpilib}
                dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_VERSION__/$pythonVersion}
                dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                dirinstall["$index"]=${dirinstall["$index"]//__PYTHON_LIB__/$pythonlib}

                dirmodule["$index"]=${dirmodule["$index"]//__COMPILO__/$compilo}
                dirmodule["$index"]=${dirmodule["$index"]//__MPI_LIB__/$mpilib}
                dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_VERSION__/$pythonVersion}
                dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                dirmodule["$index"]=${dirmodule["$index"]//__PYTHON_LIB__/$pythonlib}  

                modulefile["$index"]=${modulefile["$index"]//__COMPILO__/$compilo}
                modulefile["$index"]=${modulefile["$index"]//__MPI_LIB__/$mpilib}
                modulefile["$index"]=${modulefile["$index"]//__PYTHON_VERSION__/$pythonVersion}
                modulefile["$index"]=${modulefile["$index"]//__PYTHON_INTERPRETER__/$pythonInterpreter}
                modulefile["$index"]=${modulefile["$index"]//__PYTHON_LIB__/$pythonlib}                

                if [ "$installedPython" == "1" ];  then
                    if  [[ ! " ${libToInstall[@]} " =~ [[:space:]]1-*[[:space:]] ]]; then
                        # On a détecté un python qui ne provient pas de PAGURE, on supprime la dep au module de PAGURE
		                dependencies_module["$index"]=${dependencies_module["$index"]/python\/"$compilo"\/$pythonVersion/}
                        dependencies_module["$index"]=${dependencies_module["$index"]/python-modules\/"$compilo"\/$pythonVersion/}
            		fi                   

                fi  	
				
				if [ "$systemOS" == "cluster" ] ; then					
					# On ajoute les dépendances sauvegarder au lancement + les dépendances mise à jour avec les deps du cluster				
					dependencies_module["$index"]=`echo $moduleList ${dependencies_module["$index"]}`												
				fi

				# Si on a déjà un python installé										
				if [ "$installedPython" == "1" ]; then 		
					# On test si le module python existe									
					module show python/$compilo/${pythonVersion} &> lib_test
					libTest=$(cat lib_test | grep "ERROR" -c)
					rm -f lib_test
								
					if [ "$libTest" == "1" ] ; then
						# Il n'existe pas alors on le supprime des dépendances pour utiliser celui du système		
						dependencies_module["$index"]=${dependencies_module["$index"]/python\/"$compilo"\/${pythonVersion}/}						
					fi			
				fi 

				# On charge les dépendances               
				if [[ ! -z "${dependencies_module["$index"]}" ]] ; then
                    # On charge chaque librairie une par une
                    IFS=' ' read -r -a depToLoad <<< "${dependencies_module["$index"]}" 	
                    for libToLoad in "${depToLoad[@]}"
                    do
                        exec_module "load $libToLoad"	                       
                    done										
				fi
					
				# On teste si la librairie est déjà installée
				if [[ "${dirinstall["$index"]}" =~ .*(python-modules).* ]]; then				
					# module Python							
					$pythonInterpreter -c "import ${name["$index"]}; print(${name["$index"]}.__version__)" &> lib_test									
					libTest=$(cat lib_test | grep "ModuleNotFoundError" -c)
					
					if [ $debug == "1" ]; then      	
				   		log debug "Testing if '${name["$index"]}' exists: $(cat lib_test)"				   	
				   	fi				
								
					if [ "$libTest" == "1" ] ; then						
						alreadyInstall=false						
					else 
						versionTest=$(vercomp ${version["$index"]} $(cat lib_test))
						if [ "$versionTest" == "1" ] ; then		
							alreadyInstall=false	
						elif [ "$versionTest" == "2" ] ; then
							log warn "${name["$index"]} newest version is already installed ($(cat lib_test))"
							alreadyInstall=true
						else							
							alreadyInstall=true	
						fi							
					fi
					
					rm -f lib_test					
					
				else				
					# module normal				
					module show ${dirmodule["$index"]}/${version["$index"]} > lib_test 2>&1
					libTest=$(cat lib_test | grep "ERROR\|Failed" -c)
					rm -f lib_test
								
					if [ "$libTest" == "1" ] ; then
						alreadyInstall=false
					else
						alreadyInstall=true
					fi
				fi								
						
				if [ "$alreadyInstall" = false -o $forceReinstall == "1" ]
				then

                    if [ -d "$prefix/${dirinstall["$index"]}" ] && [[ ${dirinstall["$index"]} != python-modules* ]] && [ $forceReinstall == "1" ]		
                    then                       
                       
                        if [[ -n "${dirinstall[$index]:-}" && -d "$prefix/${dirinstall[$index]}" ]]; then
                            log info "Remove previous install of ${name["$index"]} ${version["$index"]} ${details["$index"]}"	
                            rm -rf $prefix/${dirinstall["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                        fi
                        if [[ -n "${dirmodule[$index]:-}" && -d "$moduleDir/${dirmodule[$index]}" ]]; then
                              log info "Remove previous modulefile of ${name["$index"]} ${version["$index"]} ${details["$index"]}"	
                            rm -rf $moduleDir/${dirmodule["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                        fi	
                    fi		

                    log info "Install ${name["$index"]} ${version["$index"]} ${details["$index"]}"
                    
                    if [[ ${builder["$index"]} != "pip" ]]	
                    then 					

					    cd $prefix/tgz

                        # Download
					    if [ ! -f "${filename["$index"]}" -a ! -d "${filename["$index"]}" -o $forceDownload == "1" ]; then 

						    rm -f ${filename["$index"]}
						    
						    if [[ ${url["$index"]} == "localfile" ]] 
						    then
							    log raw "......................"
							    while true; do
								    read -p "Type the absolute path of the archive file '${filename["$index"]}' : " filepath						
								    
								    if [ -f "$filepath/${filename["$index"]}" ]
								    then
									    cp $filepath/${filename["$index"]} . 2>&1 >&3 | tee -a $LOGFILE && leave
									    break;
								    else
									    echo "'$filepath/${filename["$index"]}' doesn't exists. Please try again."
								    fi
							    done
							    
						    elif [[ ${url["$index"]} == "git clone"* ]] ; then                          
                                ${url["$index"]} ${filename["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                            elif [[ -n "${url["$index"]:-}" ]]; then
							    wget ${url["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
						    fi
					    fi

                        # Extract
					    if [ -d "$prefix/src/${dirname["$index"]}" ] ; then rm -rf $prefix/src/${dirname["$index"]} ; fi

					    if [[ ${filename["$index"]} == *.tar.gz || ${filename["$index"]} == *.tgz ]] 
					    then
                            if [[ ${filename["$index"]} == *.all-in-root.* ]] ; then
                                mkdir ../src/${dirname["$index"]}
	                            tar xvfz ${filename["$index"]} -C../src/${dirname["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                            else	
        						tar xvfz ${filename["$index"]} -C../src 2>&1 >&3 | tee -a $LOGFILE && leave
                            fi
					    elif [[ ${filename["$index"]} == *.tar.xz ]] 
					    then
                            if [[ ${filename["$index"]} == *.all-in-root.* ]] ; then
                                mkdir ../src/${dirname["$index"]}
	                            tar xJf ${filename["$index"]} -C../src/${dirname["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                            else	
        						tar xJf ${filename["$index"]} -C../src 2>&1 >&3 | tee -a $LOGFILE && leave
                            fi						
						    
					    elif [[ ${filename["$index"]} == *.tar.bz2 ]] 
					    then
                            if [[ ${filename["$index"]} == *.all-in-root.* ]] ; then
                                mkdir ../src/${dirname["$index"]}
	                           tar xf ${filename["$index"]} -C../src/${dirname["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                            else	
        						tar xf ${filename["$index"]} -C../src 2>&1 >&3 | tee -a $LOGFILE && leave
                            fi	
					    elif [[ ${filename["$index"]} == *.zip ]] 
					    then
                            if [[ ${filename["$index"]} == *.all-in-root.* ]] ; then
                                mkdir ../src/${dirname["$index"]}
	                            unzip -o ${filename["$index"]} -d../src/${dirname["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
                            else	
        						unzip -o ${filename["$index"]} -d../src 2>&1 >&3 | tee -a $LOGFILE && leave
                            fi	
						    
					    elif [ -d "${filename["$index"]}" ] ; then    
                            # C'est un répertoire, on copie son contenu  
                            mkdir -p ../src/${dirname["$index"]}
						    cp -r ${filename["$index"]}/* ../src/${dirname["$index"]}/.
                        elif [[ -n "${filename["$index"]:-}" ]]; then
						    mkdir -p ../src/${dirname["$index"]}
						    mv ${filename["$index"]} ../src/${dirname["$index"]}/.
					    fi

                        # Configuration
                        if [[ -n "${dirname["$index"]:-}" ]]; then

					        cd ../src/${dirname["$index"]}

					        if [[ ! -z "${configfile["$index"]}" && ! -z "${configfilename["$index"]}" ]]
					        then			
						        echo $"${configfile["$index"]}" > ${configfilename["$index"]}		
					        fi			

					        if [[ -f "${patchfile_01["$index"]}" && ! -z "${patch_01["$index"]}" ]]
					        then		
						        echo $"${patch_01["$index"]}" > patch_to_apply.patch
						        dos2unix ${patchfile_01["$index"]}
						        patch -i patch_to_apply.patch ${patchfile_01["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
					        fi
					        if [[ -f "${patchfile_02["$index"]}" && ! -z "${patch_02["$index"]}" ]]
					        then			
						        echo $"${patch_02["$index"]}" > patch_to_apply.patch
						        dos2unix ${patchfile_02["$index"]}
						        patch -i patch_to_apply.patch ${patchfile_02["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
					        fi
					        if [[ -f "${patchfile_03["$index"]}" && ! -z "${patch_03["$index"]}" ]]
					        then			
						        echo $"${patch_03["$index"]}" > patch_to_apply.patch
						        dos2unix ${patchfile_03["$index"]}
						        patch -i patch_to_apply.patch ${patchfile_03["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
					        fi
                            			if [[ -f "${patchfile_04["$index"]}" && ! -z "${patch_04["$index"]}" ]]
					        then			
						        echo $"${patch_04["$index"]}" > patch_to_apply.patch
						        dos2unix ${patchfile_04["$index"]}
						        patch -i patch_to_apply.patch ${patchfile_04["$index"]} 2>&1 >&3 | tee -a $LOGFILE && leave
					        fi
                        fi
			        fi
					
					# Compilation #
                    if [[ -n "${builder["$index"]:-}" ]]; then
					    if [ -f "$basedir/include/builder/${builder["$index"]}.sh" ] ; then
						    source $basedir/include/builder/${builder["$index"]}.sh
					    else
						    log fail "Unable to find the builder '${builder["$index"]}'."
						    leave 1
					    fi
                    fi

                   if [[ -n "${dirinstall[$index]}" && ( ! -d "$prefix/${dirinstall[$index]}" || -z "$(ls -A "$prefix/${dirinstall[$index]}" 2>/dev/null)" ) ]]; then
                      log fail "Something was wrong during the installation because '$prefix/${dirinstall[$index]}' is empty."
					  leave 1
                   fi
					
					cd $prefix	                    				

					if [[ ! -z "${modulefile["$index"]}" ]]
					then
						if [[ ! -d "$moduleDir/${dirmodule["$index"]}" ]] ; then
							mkdir -p $moduleDir/${dirmodule["$index"]}	
						fi 

                        filtered_dependencies=$(
                            tr ' ' '\n' <<< "${dependencies_module["$index"]}" |
                            grep -vE '^cmake==[0-9]+(\.[0-9]+)*$' |
                            paste -sd ' ' -
                        )                        
						
						if [[ ${dirmodule["$index"]} == python-modules* ]]
						then						                 
						    echo $"${modulefile["$index"]/dependencies_modules/$filtered_dependencies}" > $moduleDir/${dirmodule["$index"]}/${pythonVersion}
						else                                      
						    echo $"${modulefile["$index"]/dependencies_modules/$filtered_dependencies}" > $moduleDir/${dirmodule["$index"]}/${modulefilename["$index"]} 
						fi
					fi
					
					if [ "$autoRemove" = "1" ] && [ "${builder[$index]}" != "pip" ]; 
					then
						log info "Removing archive file and source files"						
						if [ -d "$prefix/src/${dirname["$index"]}" ] ; then rm -rf $prefix/src/${dirname["$index"]} ; fi
						if [ -f "$prefix/tgz/${filename["$index"]}" ] ; then rm -f $prefix/tgz/${filename["$index"]} ; fi					
					fi

					log 0 "Install ${name["$index"]} ${version["$index"]} ${details["$index"]}"
							
				
				else

					log warn "${name["$index"]} ${version["$index"]} is already installed. Use --force-reinstall=1 --mode=manual if you want to reinstall."
				fi
			break;;
			[Nn]* )
			log skip "We skip the installation of ${name["$index"]} ${version["$index"]}"
			break ;;
			*) echo "Please answer yes or y or no or n." ;;
		esac
		done

	fi
}

if [[ ! $mode == "docker" ]]; then
	log raw "......................"
	while true; do 
		log 0 "We are now ready to install. Please check the information above"
		log raw "......................"	
		read -p "Everything is OK ? Press Enter to continue or press q to quit " yn
		case $yn in
			[Qq]*) leave 0 ;;		
			*)  break;;
		esac
	done

fi

if [ "$libToInstall" == "none" ] ; then 

	for ((group=1;group<=$maxGroup;group++)) do 

		if [[ ! -z "${groupname["$group"]}" ]]
		then	
			log step "${groupname["$group"]}"

	  		for ((lib=1;lib<=$maxFile;lib++)) do 

                install  "$group-$lib" 

			done    
  		fi  
	done
	
else
	for lib in "${libToInstall[@]}"
	do
		install "$lib"
	   
	done
fi

log 0 "Congratulation, you did it"


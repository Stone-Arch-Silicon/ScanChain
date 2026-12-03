# source ~/synopsys_env.sh  -- adds whatever Synopsys tools exist under /soft/ece_soft_1/synopsys
export SNPSLMD_LICENSE_FILE=27020@synopsys.ece.umn.edu
S=/soft/ece_soft_1/synopsys
add() { [ -d "$1" ] && export PATH="$1:$PATH"; }
export VCS_HOME=$S/vcs_2023.03; add $S/vcs_2023.03/bin
add $S/syn_2022.12/bin;  add $S/syn_2022.12/linux/syn/bin      # Design Compiler / DFT Compiler (dc_shell)
add $S/lc_2022.12/bin                                          # Library Compiler (lc_shell)
for t in $S/tmax* $S/testmax* $S/tmax2*; do add $t/bin; done   # TestMAX ATPG (tmax), if installed
export SYNOPSYS=$S/syn_2022.12

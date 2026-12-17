# OpenSSH's configure adds -fzero-call-used-regs=used, which GCC does not
# implement for Thumb-1 ("sorry, unimplemented" in ssherr.c). The ARM920T
# (ARMv4T) has no Thumb-2, so build this recipe as ARM code.
ARM_INSTRUCTION_SET = "arm"

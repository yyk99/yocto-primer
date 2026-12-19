SUMMARY = "Integer CPU benchmark (${BENCH_NAME}), for comparing ARM and Thumb code"
DESCRIPTION = "One self-contained C file: a data-dependent integer workload \
(branches, shifts, rotates, multiplies) over a 16 KB array. Prints the final \
state (identical in every build: a check), the elapsed time and the \
throughput. Run: ${BENCH_NAME} [iterations]"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI = "file://benchmark.c"

S = "${WORKDIR}"

# ARM_INSTRUCTION_SET is set by the recipe that includes this file. It adds
# -marm or -mthumb through the tune flags in CFLAGS, so the result does not
# depend on the distro default.
do_compile() {
    ${CC} ${CFLAGS} ${LDFLAGS} benchmark.c -o ${BENCH_NAME}
}

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${BENCH_NAME} ${D}${bindir}/
}

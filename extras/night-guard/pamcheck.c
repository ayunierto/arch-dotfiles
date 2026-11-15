/* pamcheck: evalúa pam_acct_mgmt (fase account) para servicio y usuario.
 * Lo usa verify.sh para comprobar pam_time sin abrir ni cerrar sesiones.
 * Salida: "ALLOW (Success)" / "DENY (...)".
 * Código de salida: 0 = ALLOW, 1 = DENY, 2 = error de PAM. */
#include <security/pam_appl.h>
#include <stdio.h>
#include <stdlib.h>

static int conv(int n, const struct pam_message **msg,
                struct pam_response **resp, void *data) {
  (void)n;
  (void)msg;
  (void)data;
  *resp = NULL;
  return PAM_CONV_ERR;
}

int main(int argc, char **argv) {
  pam_handle_t *pamh = NULL;
  struct pam_conv pc = {conv, NULL};
  int rc;

  if (argc < 3) {
    fprintf(stderr, "uso: %s <servicio> <usuario>\n", argv[0]);
    return 2;
  }

  rc = pam_start(argv[1], argv[2], &pc, &pamh);
  if (rc != PAM_SUCCESS) {
    printf("START_FAIL %s\n", pam_strerror(pamh, rc));
    return 2;
  }

  rc = pam_acct_mgmt(pamh, PAM_SILENT);
  printf("%s (%s)\n", rc == PAM_SUCCESS ? "ALLOW" : "DENY",
         pam_strerror(pamh, rc));

  pam_end(pamh, rc);
  return rc == PAM_SUCCESS ? 0 : 1;
}

# libreoffice.sh: a jig; catalog/lib.sh explains the format.
NAME="LibreOffice"
SUMMARY="Documents, spreadsheets and presentations; opens Microsoft Office files."
CATEGORY="Office & notes"
FROM="CachyOS (package installer)"
PACKAGES=(libreoffice-fresh)
PACKAGES_apt=(libreoffice) PACKAGES_dnf=(libreoffice) PACKAGES_zypper=(libreoffice)

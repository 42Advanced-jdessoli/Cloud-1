#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;

vm=$(choose_one "What is the type of installastion ?" "Local virtual machine" "Cloud virtual machine");

if [ "$vm" = "Local virtual machine" ]; then
	print_info "Local virtual machine choose";

else
	print_info "Cloud virtual machine choose";
fi

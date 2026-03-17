NAME = ft_turing
SRC_DIR = src
SRCS = $(SRC_DIR)/types.ml $(SRC_DIR)/json.ml $(SRC_DIR)/machine.ml $(SRC_DIR)/main.ml

OCAMLC ?= ocamlc
OCAMLOPT ?= ocamlopt
INCLUDES = -I $(SRC_DIR)

all: native

check-tools:
	@command -v $(OCAMLC) >/dev/null 2>&1 || { echo "Missing $(OCAMLC). Install OCaml first."; exit 1; }
	@command -v $(OCAMLOPT) >/dev/null 2>&1 || { echo "Missing $(OCAMLOPT). Install native OCaml tools first."; exit 1; }

byte: check-tools $(NAME).byte

native: check-tools $(NAME)

$(NAME).byte: $(SRCS)
	$(OCAMLC) $(INCLUDES) -o $@ $(SRCS)

$(NAME): $(SRCS)
	$(OCAMLOPT) $(INCLUDES) -o $@ $(SRCS)

clean:
	rm -f $(SRC_DIR)/*.cmi $(SRC_DIR)/*.cmo $(SRC_DIR)/*.cmx $(SRC_DIR)/*.o

fclean: clean
	rm -f $(NAME) $(NAME).byte

re: fclean all

.PHONY: all byte native clean fclean re check-tools
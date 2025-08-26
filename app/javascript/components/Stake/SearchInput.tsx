import React, { ChangeEvent } from "react";

interface SearchInputProps {
  searchTerm: string;
  handleInputChange: (e: ChangeEvent<HTMLInputElement>) => void;
  clearSearch: () => void;
}

const SearchInput = ({
  searchTerm,
  handleInputChange,
  clearSearch,
}: SearchInputProps) => {
  const isEmpty = searchTerm === "";

  return (
    <div className="search-input-wrapper">
      {isEmpty && <i className="fas fa-search search-icon" />}

      <input
        type="text"
        placeholder="Rechercher..."
        value={searchTerm}
        onChange={handleInputChange}
        className={isEmpty ? "empty" : "not-empty"}
      />

      {searchTerm && (
        <a
          className="clear-button"
          role="button"
          id="plans-filter-clear"
          onClick={clearSearch}
        >
          <i className="fas fa-times-circle"></i>
        </a>
      )}
    </div>
  );
};

export default SearchInput;

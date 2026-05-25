// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IStorage {
    function parts(uint256) external view returns (
        uint256 serialNumber,
        string memory partName,
        address manufacturer,
        address currentOwner,
        uint8 status,
        bool exists,
        uint256 weight
    );
    function certifiedManufacturers(address) external view returns (bool);
    function createPart(uint256, string memory, address) external;
    function updateOwner(uint256, address) external;
    function certifyManufacturer(address, bool) external;
    function owner() external view returns (address);
}

contract AeroTrackLogicV1 {
    
    IStorage public storageContract;
    
    constructor(address _storageContract) {
        storageContract = IStorage(_storageContract);
    }
    
    // V1: Basic manufacturing (no weight)
    function manufacturePart(uint256 _serialNumber, string memory _partName) public {
        require(storageContract.certifiedManufacturers(msg.sender), "Not certified");
        storageContract.createPart(_serialNumber, _partName, msg.sender);
    }
    
    function transferPart(uint256 _serialNumber, address _newOwner) public {
        (,,,address currentOwner,,bool exists,) = storageContract.parts(_serialNumber);
        require(exists, "Part doesn't exist");
        require(currentOwner == msg.sender, "Not owner");
        require(_newOwner != address(0), "Invalid address");
        
        storageContract.updateOwner(_serialNumber, _newOwner);
    }
    
    function addManufacturer(address _manufacturer) public {
        require(msg.sender == storageContract.owner(), "Not owner");
        storageContract.certifyManufacturer(_manufacturer, true);
    }
}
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
    function setWeight(uint256, uint256) external;
    function certifyManufacturer(address, bool) external;
    function owner() external view returns (address);
}

contract AeroTrackLogicV2 {
    
    IStorage public storageContract;
    
    constructor(address _storageContract) {
        storageContract = IStorage(_storageContract);
    }
    
    // V2: Manufacturing WITH weight requirement
    function manufacturePart(
        uint256 _serialNumber,
        string memory _partName,
        uint256 _weight  // NEW PARAMETER!
    ) public {
        require(storageContract.certifiedManufacturers(msg.sender), "Not certified");
        require(_weight > 0, "Weight must be specified");  // NEW REQUIREMENT!
        
        storageContract.createPart(_serialNumber, _partName, msg.sender);
        storageContract.setWeight(_serialNumber, _weight);  // NEW: Set weight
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
    
    // NEW FUNCTION: Update weight of existing parts
    function updateWeight(uint256 _serialNumber, uint256 _weight) public {
        (,,,address currentOwner,,bool exists,) = storageContract.parts(_serialNumber);
        require(exists, "Part doesn't exist");
        require(currentOwner == msg.sender, "Not owner");
        require(_weight > 0, "Invalid weight");
        
        storageContract.setWeight(_serialNumber, _weight);
    }
    
    // NEW FUNCTION: Get weight
    function getWeight(uint256 _serialNumber) public view returns (uint256) {
        (,,,,,, uint256 weight) = storageContract.parts(_serialNumber);
        return weight;
    }
}